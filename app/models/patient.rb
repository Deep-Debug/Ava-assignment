class Patient < ApplicationRecord
  has_many :migration_rows, dependent: :nullify
  belongs_to :last_migration_run, class_name: "MigrationRun", optional: true

  validates :health_identifier, presence: true
  validates :health_identifier_province, presence: true
  validates :health_identifier,
            uniqueness: { scope: :health_identifier_province }

  def display_name
    [first_name, middle_name, last_name].compact_blank.join(" ")
  end
end
