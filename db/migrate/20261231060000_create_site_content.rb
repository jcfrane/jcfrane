class CreateSiteContent < ActiveRecord::Migration[8.1]
  def change
    create_table :posts do |t|
      t.string :title, null: false
      t.string :slug, null: false, index: { unique: true }
      t.text :summary, null: false, default: ""
      t.text :body, null: false, default: ""
      t.string :tags, array: true, null: false, default: []
      t.datetime :published_at, index: true
      t.timestamps
    end

    create_table :projects do |t|
      t.string :name, null: false
      t.string :section, null: false, default: "open_source"
      t.text :summary, null: false, default: ""
      t.string :url, null: false, default: ""
      t.string :language, null: false, default: ""
      t.integer :stars
      t.boolean :on_home_page, null: false, default: false
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    create_table :pages do |t|
      t.string :key, null: false, index: { unique: true }
      t.string :heading, null: false
      t.text :introduction, null: false, default: ""
      t.text :away_from_keyboard, null: false, default: ""
      t.string :server_tools, null: false, default: ""
      t.string :browser_tools, null: false, default: ""
      t.string :phone_tools, null: false, default: ""
      t.string :photo_description, null: false, default: ""
      t.string :search_title, null: false, default: ""
      t.text :summary, null: false, default: ""
      t.timestamps
    end

    create_table :settings do |t|
      t.string :site_name, null: false, default: "JC Frane"
      t.text :summary, null: false, default: "I build software and write down how it went."
      t.string :github_url, null: false, default: "https://github.com/jcfrane"
      t.string :email, null: false, default: ""
      t.timestamps
    end
  end
end
