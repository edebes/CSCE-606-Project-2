module CoursesHelper
  # "ta" -> "TA", "student" -> "Student"
  def role_label(role)
    role.to_s == "ta" ? "TA" : role.to_s.capitalize
  end
end
