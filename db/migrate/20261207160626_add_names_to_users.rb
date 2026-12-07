class AddNamesToUsers < ActiveRecord::Migration[8.1]
  def change
    # Le défaut "" permet d'ajouter la contrainte NOT NULL même si des comptes existent déjà ;
    # on le retire ensuite pour que la base n'invente pas de valeur.
    add_column :users, :first_name, :string, null: false, default: ""
    add_column :users, :last_name, :string, null: false, default: ""
    change_column_default :users, :first_name, from: "", to: nil
    change_column_default :users, :last_name, from: "", to: nil
  end
end
