class CreatePatients < ActiveRecord::Migration[7.1]
  def change
    create_table :patients do |t|
      t.string :health_identifier, null: false
      t.string :health_identifier_province, null: false
      t.string :health_identifier_province_raw
      t.string :first_name
      t.string :last_name
      t.string :middle_name
      t.string :phone
      t.string :email
      t.string :address_line_1
      t.string :address_line_2
      t.string :address_province
      t.string :address_city
      t.string :address_postal_code
      t.date :date_of_birth
      t.string :sex
      t.references :last_migration_run, foreign_key: { to_table: :migration_runs }

      t.timestamps
    end

    add_index :patients,
              %i[health_identifier health_identifier_province],
              unique: true,
              name: "index_patients_on_health_identifier_and_province"
    add_index :patients, :email
  end
end
