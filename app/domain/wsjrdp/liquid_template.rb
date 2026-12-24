# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "date"
require "liquid"

# Renders a text from a Liquid template.
# An unknown variable, an unknown filter and a syntax error are problems,
# never empty text.
module Wsjrdp::LiquidTemplate
  class Error < StandardError
    attr_reader :problems

    def initialize(problems)
      @problems = problems
      super(problems.join("; "))
    end
  end

  RESOURCE_LIMITS = {render_length_limit: 200_000, render_score_limit: 200_000, assign_score_limit: 20_000}.freeze

  ENVIRONMENT = Liquid::Environment.build do |environment|
    environment.error_mode = :strict
    environment.register_filter(Wsjrdp::LiquidTemplate::Filters)
    environment.default_resource_limits = RESOURCE_LIMITS
  end

  module_function

  def render(source, assigns = {})
    text, problems = render_with_problems(source, assigns)
    raise Error, problems if problems.any?

    text
  end

  def problems(source, assigns = {}) = render_with_problems(source, assigns).last

  def render_with_problems(source, assigns)
    template = Liquid::Template.parse(source.to_s, environment: ENVIRONMENT, line_numbers: true)
    text = template.render(liquid_value(assigns), strict_variables: true, strict_filters: true)
    [text, template.errors.map(&:message).uniq]
  rescue Liquid::Error => e
    [nil, [e.message]]
  end

  # Only plain values: Liquid's list filters read every attribute of a record.
  def liquid_value(value, name = "assigns")
    case value
    when Hash then value.to_h { |key, item| [key.to_s, liquid_value(item, "#{name}.#{key}")] }
    when Array then value.map { |item| liquid_value(item, "#{name}[]") }
    when Symbol then value.to_s
    when String, Numeric, Date, Time, Liquid::Drop, true, false, nil then value
    else raise ArgumentError, "#{name} is a #{value.class}, not a plain value"
    end
  end
end
