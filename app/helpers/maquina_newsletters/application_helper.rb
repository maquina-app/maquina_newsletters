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
    # (recuerd0 + maquina_components) normally provides a richer `icon_for`;
    # this is only used when the engine renders standalone (e.g. the dummy
    # app in tests) so views never crash on a missing icon helper.
    unless method_defined?(:icon_for)
      def icon_for(name, **options)
        css = options[:class]
        content_tag(:span, name.to_s, class: ["icon", css].compact.join(" "), data: { icon: name })
      end
    end
  end
end
