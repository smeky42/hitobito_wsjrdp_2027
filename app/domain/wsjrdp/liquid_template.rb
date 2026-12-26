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

  # Gives a rendered block the strict rules and the values of the template.
  # Liquid starts it with neither.
  class Context < Liquid::Context
    def new_isolated_subcontext
      super.tap do |context|
        context.strict_variables = strict_variables
        context.strict_filters = strict_filters
        context.environments.replace(environments)
      end
    end
  end

  ENVIRONMENT = Liquid::Environment.build do |environment|
    environment.error_mode = :strict
    environment.tags.delete("include")
    environment.register_filter(Wsjrdp::LiquidTemplate::Filters)
    environment.default_resource_limits = RESOURCE_LIMITS
  end

  module_function

  # blocks finds the templates of the render tag: read_template_file(name)
  # returns the source or raises a Liquid::FileSystemError.
  def render(source, assigns = {}, blocks = nil)
    text, problems = render_with_problems(source, assigns, blocks)
    raise Error, problems if problems.any?

    text
  end

  def problems(source, assigns = {}, blocks = nil) = render_with_problems(source, assigns, blocks).last

  def syntax_problems(source)
    parse(source)
    []
  rescue Liquid::Error => e
    [e.message]
  end

  # The names of all render tags, also of those a condition skips.
  def block_names(source)
    Liquid::ParseTreeVisitor.for(parse(source).root)
      .add_callback_for(Liquid::Render) { |tag| tag.template_name_expr }.visit.flatten.compact.uniq
  rescue Liquid::Error
    []
  end

  # A template that gives exactly this text.
  def escape(text) = text.gsub(/\{(?=[{%])/, "{{ '{' }}")

  def parse(source) = Liquid::Template.parse(source.to_s, environment: ENVIRONMENT, line_numbers: true)

  def render_with_problems(source, assigns, blocks)
    template = parse(source)
    context = Context.build(environment: ENVIRONMENT, environments: liquid_value(assigns),
      registers: Liquid::Registers.new({file_system: blocks}.compact))
    text = template.render(context, strict_variables: true, strict_filters: true)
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
