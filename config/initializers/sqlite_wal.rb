# Enable WAL mode and set a sensible busy timeout when using SQLite.
ActiveSupport.on_load(:active_record) do
  begin
    callback = proc do |conn|
      next unless conn.adapter_name =~ /sqlite/i
      conn.execute("PRAGMA journal_mode=WAL;")
      conn.execute("PRAGMA busy_timeout=5000;")
    end

    # Apply to current connection if present
    callback.call(ActiveRecord::Base.connection) if ActiveRecord::Base.connected?

    # Ensure PRAGMAs are set for every future checked out connection
    ActiveRecord::Base.connection_pool.set_callback(:checkout, :after) do |conn|
      callback.call(conn)
    end
  rescue => e
    Rails.logger.warn("SQLite WAL setup skipped: #{e.class}: #{e.message}") if defined?(Rails)
  end
end
