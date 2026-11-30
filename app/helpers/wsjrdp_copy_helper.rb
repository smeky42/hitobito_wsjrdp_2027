# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module WsjrdpCopyHelper
  # The icon that copies a text as it is, spaces kept, through the core's
  # handler for a[data-copy-to-clipboard]; the handler reads the attribute off
  # the clicked element, so the icon inside lets clicks through.
  def wsjrdp_copy_icon(text)
    return if text.blank?

    link_to("#", class: "text-muted ms-1", title: t("global.button.copy"), "aria-label": t("global.button.copy"),
      data: {copy_to_clipboard: text}) do
      tag.span(icon(:copy, filled: false), style: "pointer-events: none")
    end
  end

  # A labeled attribute with the icon that copies its value.
  def wsjrdp_labeled_copyable_attr(obj, attr, value = obj.public_send(attr))
    labeled(captionize(attr, obj.class)) { safe_join([format_attr(obj, attr), wsjrdp_copy_icon(value.to_s)]) }
  end
end
