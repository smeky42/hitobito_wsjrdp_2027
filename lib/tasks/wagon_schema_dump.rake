# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

# In the wagon, the tasks of the core start with "app:", but the core calls these
# two without it. This file is also loaded inside "app:". There, the tasks would
# call themselves without end.
if Rake.application.current_scope.path.empty? && Rake::Task.task_defined?("app:wagon:schema_dump")
  Rake::Task.define_task("db:schema:dump") { Rake::Task["app:db:schema:dump"].invoke }

  # A test setup must not overwrite db/schema.rb.
  Rake::Task.define_task("wagon:schema_dump") do
    Rake::Task["app:wagon:schema_dump"].invoke unless Rails.env.test?
  end
end
