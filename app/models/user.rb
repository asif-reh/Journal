class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :notes, dependent: :destroy
  has_many :goals, dependent: :destroy

  def learning_streak
    days = notes.group_by_day(:date).count.keys.sort
    return 0 if days.empty?

    streak = 0
    i = 0
    while days.include?(Date.today - i.days)
      streak += 1
      i += 1
    end
    streak
  end
end
