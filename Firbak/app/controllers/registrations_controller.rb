# Issue #62 - new users create their own (student) account.
class RegistrationsController < ApplicationController
  def new
    # Someone already logged in doesn't need a second account from this browser.
    if logged_in?
      redirect_to root_path, notice: "You are already logged in."
      return
    end
    @user = User.new
  end

  def create
    # Role is never taken from the form: every new account is a student.
    # Instructors change roles from their own page (#64).
    @user = User.new(registration_params.merge(role: "student"))

    if @user.save(context: :registration)
      # New session id after sign-up, so an id from before login can't be reused (session fixation).
      reset_session
      session[:user_id] = @user.id
      redirect_to join_session_path, notice: "Welcome, #{@user.name}! Your student account is ready."
    else
      flash.now[:alert] = "Please fix the problems below."
      render :new, status: :unprocessable_content
    end
  end

  private

  # Only these four fields are accepted; the role is never read from the form.
  def registration_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end
end
