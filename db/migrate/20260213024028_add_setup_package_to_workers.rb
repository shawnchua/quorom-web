class AddSetupPackageToWorkers < ActiveRecord::Migration[8.1]
  def change
    add_reference :workers, :setup_package, null: true, foreign_key: true
  end
end
