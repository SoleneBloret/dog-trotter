import { Controller } from "@hotwired/stimulus"

// Critères de balade : position de départ (géolocalisation), mode Durée / Distance,
// encadré d'estimation recalculé avec la vitesse de référence (marche ou course).
export default class extends Controller {
  static targets = ["lat", "lng", "positionCard", "positionLabel", "positionError",
                    "durationPanel", "distancePanel", "estimate", "submit"]
  static values = { speeds: Object }

  connect() {
    if (this.latTarget.value && this.lngTarget.value) {
      this.showPosition()
    } else {
      this.locate()
    }
    this.refresh()
  }

  locate() {
    this.positionLabelTarget.textContent = "Recherche de votre position…"
    if (!("geolocation" in navigator)) return this.showPositionError()

    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        this.latTarget.value = coords.latitude.toFixed(6)
        this.lngTarget.value = coords.longitude.toFixed(6)
        this.showPosition()
      },
      () => this.showPositionError(),
      { enableHighAccuracy: true, timeout: 10000, maximumAge: 60000 }
    )
  }

  refresh() {
    const distanceMode = this.mode === "distance"
    this.togglePanel(this.durationPanelTarget, !distanceMode)
    this.togglePanel(this.distancePanelTarget, distanceMode)
    this.estimateTarget.querySelector("span").innerHTML = this.estimateHtml(distanceMode)
  }

  submit(event) {
    if (this.latTarget.value && this.lngTarget.value) return

    event.preventDefault()
    this.showPositionError()
  }

  // --- private

  get mode() {
    return this.element.querySelector("input[name=mode]:checked")?.value
  }

  checkedValue(name) {
    return this.element.querySelector(`input[name="walk[${name}]"]:checked`)?.value
  }

  togglePanel(panel, visible) {
    panel.hidden = !visible
    panel.disabled = !visible
  }

  estimateHtml(distanceMode) {
    const activity = this.checkedValue("activity") || "walk"
    const speed = this.speedsValue[activity]
    const how = activity === "run" ? "en courant" : "à pied"

    if (distanceMode) {
      const meters = Number(this.checkedValue("target_distance"))
      if (!meters) return "Choisissez une distance"
      return `Durée estimée : <strong>≈ ${this.durationLabel(Math.round(meters / 1000 / speed * 60))}</strong> ${how}`
    }
    const minutes = Number(this.checkedValue("target_duration"))
    if (!minutes) return "Choisissez une durée"
    const km = (minutes / 60 * speed).toLocaleString("fr-FR", { maximumFractionDigits: 1 })
    return `Distance estimée : <strong>≈ ${km} km</strong> ${how}`
  }

  durationLabel(minutes) {
    const hours = Math.floor(minutes / 60)
    const rest = minutes % 60
    if (hours === 0) return `${rest} min`
    return rest === 0 ? `${hours} h` : `${hours} h ${String(rest).padStart(2, "0")}`
  }

  showPosition() {
    this.positionLabelTarget.textContent = "Ma position actuelle"
    this.positionCardTarget.classList.remove("criteria__position--error")
    this.positionErrorTarget.hidden = true
  }

  showPositionError() {
    this.positionLabelTarget.textContent = "Position introuvable"
    this.positionCardTarget.classList.add("criteria__position--error")
    this.positionErrorTarget.hidden = false
  }
}
