require "csv"

class PatientCsvImporter
  class ImportError < StandardError; end

  EXPECTED_HEADERS = {
    health_identifier: "health identifier",
    health_identifier_province: "health identifier province",
    first_name: "first name",
    last_name: "last name",
    middle_name: "middle name",
    phone: "phone",
    email: "email",
    address_line_1: "address 1",
    address_line_2: "address 2",
    address_province: "address province",
    address_city: "address city",
    address_postal_code: "address postal code",
    date_of_birth: "date of birth",
    sex: "sex"
  }.freeze

  UNKNOWN_VALUES = %w[unknown unkown n/a na null none].freeze

  PROVINCES = {
    "ab" => "AB", "alberta" => "AB",
    "bc" => "BC", "british columbia" => "BC",
    "mb" => "MB", "manitoba" => "MB",
    "nb" => "NB", "new brunswick" => "NB",
    "nl" => "NL", "newfoundland" => "NL", "newfoundland and labrador" => "NL",
    "ns" => "NS", "nova scotia" => "NS",
    "nt" => "NT", "northwest territories" => "NT",
    "nu" => "NU", "nunavut" => "NU",
    "on" => "ON", "ontario" => "ON",
    "pe" => "PE", "pei" => "PE", "prince edward island" => "PE",
    "qc" => "QC", "quebec" => "QC",
    "sk" => "SK", "saskatchewan" => "SK",
    "yt" => "YT", "yukon" => "YT"
  }.freeze

  EMAIL_FORMAT = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/

  def initialize(migration_run:, io:)
    @migration_run = migration_run
    @io = io
    @stats = Hash.new(0)
    @seen_keys = Hash.new(0)
  end

  def call
    @io.rewind if @io.respond_to?(:rewind)
    csv = CSV.new(@io, headers: true, header_converters: ->(header) { normalize_header(header) })
    first_row = csv.shift
    raise ImportError, "CSV contains no patient rows." if first_row.nil?

    validate_headers!(first_row.headers)
    process_row(first_row.to_h, 2)

    csv.each.with_index(3) do |row, row_number|
      process_row(row.to_h, row_number)
    end

    @stats[:imported_count] = @stats[:created_count] + @stats[:updated_count] + @stats[:unchanged_count]
    @migration_run.mark_completed!(@stats)
    @migration_run
  rescue CSV::MalformedCSVError => e
    raise ImportError, "CSV could not be parsed: #{e.message}"
  end

  private

  attr_reader :migration_run

  def process_row(raw_row, row_number)
    @stats[:total_rows] += 1

    normalized = normalize_row(raw_row)
    warnings = normalized.delete(:warnings)
    errors = identity_errors(normalized)
    key = [normalized[:health_identifier], normalized[:health_identifier_province]].join("|")

    if normalized[:health_identifier].present? && normalized[:health_identifier_province].present?
      @seen_keys[key] += 1
      if @seen_keys[key] > 1
        warnings << "Duplicate patient key appears more than once in this file; latest row values were applied."
        @stats[:duplicate_key_count] += 1
      end
    end

    if errors.any?
      @stats[:skipped_count] += 1
      @stats[:rows_with_warnings_count] += 1 if warnings.any?

      create_row_log!(
        row_number:,
        status: :skipped,
        action: :skipped_row,
        normalized:,
        raw_row:,
        warnings:,
        errors:
      )
      return
    end

    patient = Patient.find_or_initialize_by(
      health_identifier: normalized[:health_identifier],
      health_identifier_province: normalized[:health_identifier_province]
    )

    attributes = patient_attributes(normalized).merge(last_migration_run: migration_run)
    action = upsert_patient(patient, attributes)
    @stats[:"#{action}_count"] += 1
    @stats[:rows_with_warnings_count] += 1 if warnings.any?

    create_row_log!(
      row_number:,
      status: :imported,
      action:,
      patient:,
      normalized:,
      raw_row:,
      warnings:,
      errors: []
    )
  rescue ActiveRecord::RecordInvalid => e
    @stats[:failed_count] += 1

    create_row_log!(
      row_number:,
      status: :failed,
      action: :failed_row,
      normalized: normalized || {},
      raw_row: raw_row || {},
      warnings: warnings || [],
      errors: e.record.errors.full_messages
    )
  end

  def upsert_patient(patient, attributes)
    if patient.new_record?
      patient.assign_attributes(attributes)
      patient.save!
      :created
    elsif patient_attributes_changed?(patient, attributes)
      patient.update!(attributes)
      :updated
    else
      patient.update!(last_migration_run: migration_run)
      :unchanged
    end
  end

  def patient_attributes_changed?(patient, attributes)
    attributes.except(:last_migration_run).any? do |attribute, value|
      patient.public_send(attribute) != value
    end
  end

  def create_row_log!(row_number:, status:, action:, normalized:, raw_row:, warnings:, errors:, patient: nil)
    MigrationRow.create!(
      migration_run:,
      patient:,
      row_number:,
      status:,
      action:,
      health_identifier: normalized[:health_identifier],
      health_identifier_province: normalized[:health_identifier_province],
      warnings:,
      error_messages: errors,
      raw_data: raw_row
    )
  end

  def normalize_row(row)
    warnings = []

    health_identifier = clean_value(row[:health_identifier])
    province = normalize_province(row[:health_identifier_province])
    dob = normalize_date(row[:date_of_birth])
    email = normalize_email(row[:email])
    phone = normalize_phone(row[:phone])
    sex = normalize_sex(row[:sex])
    address_province = normalize_province(row[:address_province])

    warnings << "Invalid date of birth was omitted." if present_non_unknown?(row[:date_of_birth]) && dob.nil?
    warnings << "Invalid email was omitted." if present_non_unknown?(row[:email]) && email.nil?
    warnings << "Invalid phone number was omitted." if present_non_unknown?(row[:phone]) && phone.nil?
    warnings << "Sex value was not recognized and was stored as unknown." if present_non_unknown?(row[:sex]) && sex == "U"
    warnings << "Health identifier province was not recognized." if present_non_unknown?(row[:health_identifier_province]) && province.nil?
    warnings << "Address province was not recognized." if present_non_unknown?(row[:address_province]) && address_province.nil?
    warnings << "Address line 1 is missing." if clean_value(row[:address_line_1]).nil?
    warnings << "Postal code is missing." if clean_value(row[:address_postal_code]).nil?

    {
      health_identifier:,
      health_identifier_province: province,
      health_identifier_province_raw: clean_value(row[:health_identifier_province]),
      first_name: titleize_name(row[:first_name]),
      last_name: titleize_name(row[:last_name]),
      middle_name: titleize_name(row[:middle_name]),
      phone:,
      email:,
      address_line_1: clean_value(row[:address_line_1]),
      address_line_2: clean_value(row[:address_line_2]),
      address_province:,
      address_city: titleize_name(row[:address_city]),
      address_postal_code: normalize_postal_code(row[:address_postal_code]),
      date_of_birth: dob,
      sex:,
      warnings:
    }
  end

  def patient_attributes(normalized)
    normalized.except(:warnings)
  end

  def identity_errors(normalized)
    errors = []
    errors << "Health identifier is missing or unknown." if normalized[:health_identifier].blank?
    errors << "Health identifier province is missing or invalid." if normalized[:health_identifier_province].blank?
    errors
  end

  def validate_headers!(headers)
    headers ||= []
    missing = EXPECTED_HEADERS.keys - headers
    return if missing.empty?

    readable = missing.map { |header| EXPECTED_HEADERS.fetch(header) }.join(", ")
    raise ImportError, "CSV is missing required headers: #{readable}"
  end

  def normalize_header(header)
    EXPECTED_HEADERS.key(header.to_s.strip.downcase)
  end

  def clean_value(value)
    cleaned = value.to_s.strip
    return nil if cleaned.blank?
    return nil if UNKNOWN_VALUES.include?(cleaned.downcase)

    cleaned
  end

  def present_non_unknown?(value)
    clean_value(value).present?
  end

  def normalize_province(value)
    cleaned = clean_value(value)
    return nil if cleaned.nil?

    PROVINCES[cleaned.downcase]
  end

  def normalize_date(value)
    cleaned = clean_value(value)
    return nil if cleaned.nil?

    Date.iso8601(cleaned)
  rescue Date::Error
    nil
  end

  def normalize_email(value)
    cleaned = clean_value(value)&.downcase
    return nil if cleaned.nil?

    cleaned.match?(EMAIL_FORMAT) ? cleaned : nil
  end

  def normalize_phone(value)
    cleaned = clean_value(value)
    return nil if cleaned.nil?

    digits = cleaned.gsub(/\D/, "")
    digits = digits[1..] if digits.length == 11 && digits.start_with?("1")
    digits.length == 10 ? digits : nil
  end

  def normalize_sex(value)
    cleaned = clean_value(value)&.downcase
    return nil if cleaned.nil?

    case cleaned
    when "m", "male" then "M"
    when "f", "female" then "F"
    when "o", "other" then "O"
    else "U"
    end
  end

  def normalize_postal_code(value)
    cleaned = clean_value(value)
    return nil if cleaned.nil?

    cleaned.upcase.gsub(/\s+/, "")
  end

  def titleize_name(value)
    cleaned = clean_value(value)
    return nil if cleaned.nil?

    cleaned.split(/\s+/).map { |part| part[0].upcase + part[1..].to_s.downcase }.join(" ")
  end
end
