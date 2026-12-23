# frozen_string_literal: true

# LOCAL DEV ONLY. In the wagon, all tasks of the app start with "app:". But
# `rails app:db:migrate:down` also looks for the tasks below without "app:" and
# stops if they do not exist. So this file defines them as empty tasks.
#
# They must not write the schema: db/schema.rb is maintained by hand.
%w[db:_dump db:_dump_rails].each do |name|
  Rake::Task.define_task(name) {} unless Rake::Task.task_defined?(name)
end
