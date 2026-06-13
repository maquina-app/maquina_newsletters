module MaquinaNewsletters
  module ApplicationHelper
    # Maps a newsletter's status to a maquina_components badge variant.
    # Per spec §4 / theming knowledge:
    #   draft               -> :secondary
    #   approved/scheduled  -> :default
    #   sending             -> :warning
    #   sent                -> :success
    #   failed              -> :destructive
    def status_badge_variant(newsletter)
      case newsletter.status
      when "sent"      then :success
      when "sending"   then :warning
      when "failed"    then :destructive
      when "approved", "scheduled" then :default
      else :secondary
      end
    end

    # Fallback icon renderer for the engine's own views. The host app
    # (recuerd0 + maquina_components) normally provides a richer `icon_for`
    # via MaquinaComponents::IconsHelper; this placeholder is only used when
    # the engine renders standalone WITHOUT that gem, so views never crash on
    # a missing icon helper.
    #
    # The guard checks for the real gem helper rather than `method_defined?`:
    # at the point this module is defined, `icon_for` is never yet defined on
    # *this* module, so a `method_defined?` guard would always install the
    # placeholder — and then, when both helpers are mixed into a view (host
    # apps set `include_all_helpers = true`), this placeholder could shadow the
    # gem's real SVG `icon_for`. Skipping the definition entirely when the gem
    # is present guarantees the real icons win.
    gem_icons_helper = defined?(MaquinaComponents) &&
      MaquinaComponents.const_defined?(:IconsHelper)

    unless gem_icons_helper
      def icon_for(name, **options)
        css = options[:class]
        content_tag(:span, name.to_s, class: ["icon", css].compact.join(" "), data: { icon: name })
      end
    end
  end
end
