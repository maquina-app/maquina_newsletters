# This configuration was authored by Puma
#
# Be sure to review the full documentation to improve on this:
# https://puma.io/documentation

environment ::Rails.env
threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)

# Configure the application's maximum number of threads
worker_count = threads_count
threads worker_count, worker_count

# Specifies the `port` that Puma will listen on to receive requests; default is 3000.
port ENV.fetch("PORT", 3000)

# Allow puma to be restarted by `bin/rails restart` command.
plugin :tmp_restart

# Run Solid Queue in the Puma process (development) so scheduled sends fire
# without a separate worker. Skipped in test (the suite uses the :test adapter).
plugin :solid_queue unless ::Rails.env.test?
