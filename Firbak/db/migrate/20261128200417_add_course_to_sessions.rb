class AddCourseToSessions < ActiveRecord::Migration[8.1]
  def change
    add_reference :sessions, :course, foreign_key: true
  end
end
