# Renamed to Course since Class might conflict as an object

class Course < ApplicationRecord
    # Excludes possible confusing characters: I, O, 1, 0
    CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".chars.freeze
    CODE_LENGTH = 6

    belongs_to :owner, class_name: "User"

    has_many :course_memberships, dependent: :destroy
    has_many :members, through: :course_memberships, source: :user
    # Deleting a course keeps its past sessions (course_id becomes nil) so summaries aren't lost.
    has_many :sessions, dependent: :nullify 
    has_and_belongs_to_many :question_sets

    has_many :instructors, -> { where(course_memberships: { role: "instructor" }) },
                through: :course_memberships, source: :user
    has_many :tas, -> { where(course_memberships: { role: "ta" }) },
                through: :course_memberships, source: :user
    has_many :students, -> { where(course_memberships: { role: "student" }) },
                through: :course_memberships, source: :user

    normalizes :code, with: ->(code) { code.to_s.strip.upcase }

    before_validation :assign_code, on: :create

    validates :name, presence: true
    validates :code, presence: true, uniqueness: true
    validate :owner_must_be_instructor

    # Adds the owner as an instructor member in the same save, so a course is never left without an instructor.
    def self.create_for(owner, attributes = {})
        course = new(attributes)
        course.owner = owner
        course.course_memberships.build(user: owner, role: "instructor")
        course.save
        course
    end

    def self.generate_unique_code
        loop do
            code = Array.new(CODE_LENGTH) { CODE_CHARS[SecureRandom.random_number(CODE_CHARS.size)] }.join
            break code unless exists?(code: code)
        end
    end

    # The member's role comes from their account, not the form, so a student can't join as an instructor.
    def join(user, submitted_code)
        return :invalid_code if submitted_code.blank? || submitted_code.to_s.strip.upcase != code
        return :already_member if member?(user)

        add_member(user, user.role) ? :ok : :error
    end

    def add_member(user, role)
        membership = course_memberships.find_or_initialize_by(user: user)
        membership.role = role.to_s.downcase
        membership.save
    end

    def remove_member(user)
        course_memberships.where(user: user).destroy_all.any?
    end

    def enrolled_students
        students
    end

    def member?(user)
        course_memberships.exists?(user: user)
    end

    def role_of(user)
        course_memberships.find_by(user: user)&.role
    end

    def instructor?(user)
        role_of(user) == "instructor"
    end

    # Check to see if given user is a TA
    def ta?(user)
      role_of(user) == "ta"
    end

    # Determine if specified user can give live feedback
    def user_can_give_live_feedback?(user)
        # TAs and instructors can provide live feedback
      instructor?(user) || ta?(user)
    end

    # Sorted by roles (instructors, TAs, students) first, then by name.
    def roster
        course_memberships.to_a.sort_by do |membership|
            [ CourseMembership::ROLES.index(membership.role), membership.user.name.downcase ]
        end
    end

    private

    def assign_code
        self.code = self.class.generate_unique_code if code.blank?
    end

    def owner_must_be_instructor
        return if owner.nil? || owner.can_create_courses?

        errors.add(:owner, "must be an instructor")
    end
end
