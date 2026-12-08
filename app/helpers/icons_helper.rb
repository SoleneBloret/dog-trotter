# Icônes de la maquette (trait 2 px, 24×24), en SVG inline pour suivre la couleur du texte.
module IconsHelper
  ICONS = {
    paw: '<ellipse cx="12" cy="16" rx="4.6" ry="3.8"/><circle cx="5.8" cy="10" r="2"/>' \
         '<circle cx="9.8" cy="6.2" r="2"/><circle cx="14.2" cy="6.2" r="2"/><circle cx="18.2" cy="10" r="2"/>',
    user: '<circle cx="12" cy="8.5" r="3.8"/><path d="M4.5 20c1.2-3.8 4-5.5 7.5-5.5s6.3 1.7 7.5 5.5"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
    route: '<path d="M7 18c-3 0-4-3.5-2-5.5s5-1 6-4 3-4.5 6-3.5 3.5 4.5 1.5 7-2 5-5 6-6.5 0-6.5 0z"/>' \
           '<circle cx="7" cy="18" r="1.6"/>',
    history: '<path d="M4 12a8 8 0 1 0 2.4-5.7"/><path d="M4 4.5V8h3.5"/><path d="M12 8v4l2.5 1.5"/>',
    back: '<path d="M15 5l-7 7 7 7"/>',
    chevron: '<path d="M9 5l7 7-7 7"/>',
    pin: '<path d="M12 21s-7-6.2-7-11.5a7 7 0 0 1 14 0C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/>',
    locate: '<circle cx="12" cy="12" r="7.5"/><circle cx="12" cy="12" r="2.5"/>' \
            '<path d="M12 2v3M12 19v3M2 12h3M19 12h3"/>',
    walk: '<circle cx="13" cy="4.5" r="2"/><path d="M10 21l2-6-2.5-3 1-4.5L14 10l3 1.5"/>' \
          '<path d="M12 15l3 2 1 4"/><path d="M10.5 7.5L7 10v3"/>',
    run: '<circle cx="15" cy="4.5" r="2"/><path d="M5 20l4-1 2-4"/><path d="M11 15l3 2v4"/>' \
         '<path d="M8 10l3-3h4l2 4 3 1"/><path d="M11 7l2 6"/>',
    refresh: '<path d="M20 12a8 8 0 1 1-2.3-5.6"/><path d="M20 4v4.5h-4.5"/>',
    calendar: '<rect x="4" y="5.5" width="16" height="14.5" rx="2.5"/><path d="M4 10h16M8.5 3.5v4M15.5 3.5v4"/>',
    gauge: '<path d="M4 17a8 8 0 1 1 16 0"/><path d="M12 17l4-5"/>',
    steps: '<path d="M8 3c2 0 2.5 2.5 2.5 5s-1 4-2.5 4-2.5-1.5-2.5-4S6 3 8 3z"/><path d="M6 15h4.5"/>' \
           '<path d="M16 9c2 0 2.5 2.5 2.5 5s-1 4-2.5 4-2.5-1.5-2.5-4S14 9 16 9z"/><path d="M14 21h4.5"/>',
    alert: '<circle cx="12" cy="12" r="9"/><path d="M12 7.5v5.5"/><circle cx="12" cy="16.5" r="0.6"/>'
  }.freeze

  # Décoratif par défaut (aria-hidden) : le texte voisin ou un aria-label porte le sens.
  SVG_ATTRIBUTES = {
    viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", focusable: false,
    stroke_width: 2, stroke_linecap: "round", stroke_linejoin: "round", aria_hidden: true
  }.transform_keys { |key| key.to_s.dasherize }.freeze

  def icon(name, size: 22, **)
    tag.svg(ICONS.fetch(name.to_sym).html_safe, width: size, height: size, **SVG_ATTRIBUTES, **)
  end
end
