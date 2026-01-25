class DropActiveAdminTables < ActiveRecord::Migration[8.1]
  def up
    drop_table :admin_users if table_exists?(:admin_users)
    drop_table :active_admin_comments if table_exists?(:active_admin_comments)
  end

  def down
    # This is irreversible since we're removing ActiveAdmin completely
    raise ActiveRecord::IrreversibleMigration
  end
end
