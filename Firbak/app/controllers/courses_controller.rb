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

  def update_member_role
    course = Course.find(params[:id])

    unless course.instructor?(current_user)
      return redirect_to courses_path, alert: "You are not authorized to do that"
    end

    membership = course.course_memberships.find_by(user_id: params[:user_id])
    return head :not_found unless membership

    role = params[:role].to_s
    unless CourseMembership::ROLES.include?(role)
      return redirect_to courses_path, alert: "Invalid course role"
    end

    is_course_owner = course.owner_id == current_user.id
    is_target_owner = course.owner_id == membership.user_id
    if (role == "instructor" && !is_course_owner) || (is_target_owner && role != "instructor")
      return redirect_to courses_path, alert: "You are not authorized to do that"
    end

    if membership.update(role: role)
      redirect_to courses_path, notice: "Role updated"
    else
      redirect_to courses_path, alert: membership.errors.full_messages.to_sentence
    end
  end

  private

  def course_params
    params.require(:course).permit(:name)
  end
end
