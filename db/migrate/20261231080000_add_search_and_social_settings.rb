class AddSearchAndSocialSettings < ActiveRecord::Migration[8.1]
  def change
    change_table :settings do |t|
      t.string :x_username, null: false, default: ""
      t.string :google_verification, null: false, default: ""
      t.boolean :listed_in_search, null: false, default: true
    end
  end
end
