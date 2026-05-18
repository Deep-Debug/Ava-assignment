class PatientsController < ApplicationController
  def index
    @patients = Patient.order(:health_identifier_province, :health_identifier)
  end

  def destroy_all
    deleted_count = Patient.count
    Patient.destroy_all

    redirect_to patients_path, notice: "Emptied patients table. Deleted #{deleted_count} patients."
  end
end
