class AddOwnerAndCodeToCourses < ActiveRecord::Migration[8.1]
  def change
    add_reference :courses, :owner, null: false, foreign_key: { to_table: :users }
    add_column :courses, :code, :string, null: false
    add_index :courses, :code, unique: true
  end
end
