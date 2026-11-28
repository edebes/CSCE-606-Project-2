class CoursesController < ApplicationController
  before_action :require_login
  before_action :require_instructor, only: [ :new, :create ]

  def index
    @courses = current_user.courses
                           .preload(course_memberships: :user)
                           .order(:name)
                           .load
  end

  def new
    @course = Course.new
  end

  def create
    @course = Course.create_for(current_user, course_params)

    if @course.persisted?
      redirect_to courses_path,
                  notice: "Course created. Share the join code #{@course.code} with your class."
    else
      flash.now[:alert] = "Please fix the problems below."
      render :new, status: :unprocessable_content
    end
  end

  def join
    code = params[:course_code].to_s
    course = Course.find_by(code: code) if code.present?
    result = course ? course.join(current_user, code) : :invalid_code

    case result
    when :ok
      redirect_to courses_path, notice: "Joined #{course.name}"
    when :already_member
      redirect_to courses_path, notice: "You are already in #{course.name}"
    else
      redirect_to courses_path, alert: "Invalid course code"
    end
  end

  private

  def course_params
    params.require(:course).permit(:name)
  end
end