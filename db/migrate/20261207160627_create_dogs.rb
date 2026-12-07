class CreateDogs < ActiveRecord::Migration[8.1]
  def change
    create_table :dogs do |t|
      # Index unique : un seul chien par utilisateur en V1 (à retirer en V2).
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :name, null: false
      t.string :breed
      t.integer :sex, null: false
      t.integer :size, null: false

      t.timestamps
    end
  end
end
