class AddCms < ActiveRecord::Migration[8.1]
  def change
    # A draft can keep the date it is planned for, so the date alone can't say what is public.
    add_column :posts, :published, :boolean, null: false, default: false
    up_only { execute "UPDATE posts SET published = TRUE WHERE published_at IS NOT NULL" }

    create_table :users do |t|
      t.string :email, null: false, index: { unique: true }
      t.string :password_digest, null: false
      t.timestamps
    end

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.timestamps
    end

    # Pictures used inside posts and pages.
    create_table :images do |t|
      t.timestamps
    end
  end
end
