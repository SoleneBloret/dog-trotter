import { Controller } from "@hotwired/stimulus"
import * as L from "leaflet"
import { RouteTracker, pathLength, haversine } from "guidance/route_tracker"

// Couleurs de la charte (config/_colors.scss).
const PETROL = "#025054"
const ORANGE = "#DD4E28"
const BURGUNDY = "#770523"
const PEONY = "#FAD2E1"

const MIN_STEP_M = 10         // on n'enregistre pas les micro-déplacements (bruit GPS)
const MAX_ACCURACY_M = 30     // positions trop imprécises ignorées
const SYNC_EVERY_MS = 20000   // envoi du tracé au serveur

// Flèches du bandeau selon le type d'étape openrouteservice
// (https://giscience.github.io/openrouteservice/api-reference/endpoints/directions/instruction-types).
const ARROWS = {
  left: '<path d="M16 20V11a3 3 0 0 0-3-3H6"/><path d="M10 4L6 8l4 4"/>',
  right: '<path d="M8 20V11a3 3 0 0 1 3-3h7"/><path d="M14 4l4 4-4 4"/>',
  straight: '<path d="M12 20V5"/><path d="M6 11l6-6 6 6"/>',
  uturn: '<path d="M8 20V9a4 4 0 0 1 8 0v4"/><path d="M12 10l4 4 4-4"/>',
  roundabout: '<circle cx="12" cy="10" r="4"/><path d="M12 14v6"/><path d="M15 4l1.5 3-3 .5"/>',
  goal: '<path d="M6 21V4"/><path d="M6 4h11l-2 4 2 4H6"/>',
  locate: '<circle cx="12" cy="12" r="7.5"/><circle cx="12" cy="12" r="2.5"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3"/>'
}
const ARROW_BY_TYPE = { 0: "left", 2: "left", 4: "left", 12: "left", 1: "right", 3: "right", 5: "right", 13: "right",
                        6: "straight", 7: "roundabout", 8: "roundabout", 9: "uturn", 10: "goal" }
const DIRECTIONS = ["au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest"]

// Balade en cours : suit la position, colore la boucle parcourue, affiche le prochain virage.
export default class extends Controller {
  static targets = ["map", "banner", "bannerIcon", "bannerTitle", "bannerDetail", "sheet",
                    "percent", "progress", "progressBar", "walked", "remaining", "eta", "trackField"]
  static values = { geojson: Object, lat: Number, lng: Number, track: Array, detoured: Boolean,
                    trackUrl: String, speed: Number }

  connect() {
    const feature = this.geojsonValue.features[0]
    const steps = (feature.properties?.segments || []).flatMap((segment) => segment.steps || [])
    this.tracker = new RouteTracker(feature.geometry.coordinates, steps)
    this.track = []
    this.pending = []
    this.follow = true

    this.setupMap(feature)
    // Rechargement de la page : on rejoue le tracé déjà enregistré.
    this.trackValue.forEach((point) => this.addPoint(point, { save: false }))
    this.tracker.detoured ||= this.detouredValue
    this.render()

    this.watchId = navigator.geolocation?.watchPosition(
      (position) => this.onPosition(position),
      (error) => this.onPositionError(error),
      { enableHighAccuracy: true, maximumAge: 2000, timeout: 20000 }
    )
    if (!navigator.geolocation) this.onPositionError()
    this.syncTimer = setInterval(() => this.sync(), SYNC_EVERY_MS)
    this.keepScreenOn()
  }

  disconnect() {
    if (this.watchId != null) navigator.geolocation.clearWatch(this.watchId)
    clearInterval(this.syncTimer)
    document.removeEventListener("visibilitychange", this.onVisible)
    this.wakeLock?.release()
    this.sync()
    this.map?.remove()
  }

  // --- Carte ---

  setupMap(feature) {
    this.map = L.map(this.mapTarget, { zoomControl: false }).setView([this.latValue, this.lngValue], 15)
    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> · openrouteservice'
    }).addTo(this.map)

    const loop = L.geoJSON(feature, { style: { color: ORANGE, weight: 6, opacity: 1 } }).addTo(this.map)
    this.doneLayer = L.layerGroup().addTo(this.map)
    L.circleMarker([this.latValue, this.lngValue], { radius: 8, color: "#FFFFFF", weight: 4, fillColor: ORANGE, fillOpacity: 1 }).addTo(this.map)
    this.halo = L.circleMarker([0, 0], { radius: 18, stroke: false, fillColor: PEONY, fillOpacity: 0.75 })
    this.me = L.circleMarker([0, 0], { radius: 9, color: "#FFFFFF", weight: 4, fillColor: BURGUNDY, fillOpacity: 1 })

    // La boucle est centrée entre le bandeau de virage et la feuille « Balade en cours ».
    this.map.fitBounds(loop.getBounds(), {
      paddingTopLeft: [16, this.visibleTop()], paddingBottomRight: [16, this.mapTarget.clientHeight - this.visibleBottom()]
    })
    this.map.on("dragstart", () => { this.follow = false })
  }

  visibleTop() { return this.bannerTarget.offsetTop + this.bannerTarget.offsetHeight + 16 }
  visibleBottom() { return this.sheetTarget.offsetTop - 16 }

  recenter() {
    this.follow = true
    if (this.position) this.centerOn(this.position)
    else this.map.fitBounds(L.geoJSON(this.geojsonValue).getBounds())
  }

  // Centre le point dans la zone visible (entre le bandeau et la feuille), pas au milieu de l'écran.
  centerOn([lng, lat]) {
    const zoom = this.map.getZoom()
    const offset = (this.visibleTop() + this.visibleBottom()) / 2 - this.map.getSize().y / 2
    const point = this.map.project([lat, lng], zoom).subtract([0, offset])
    this.map.setView(this.map.unproject(point, zoom), zoom, { animate: true })
  }

  // --- Position ---

  onPosition({ coords }) {
    if (coords.accuracy > MAX_ACCURACY_M) return
    this.addPoint([coords.longitude, coords.latitude], { save: true, accuracy: coords.accuracy })
    this.render()
    if (this.follow) this.centerOn(this.position)
  }

  // Immobile, le GPS « dérive » de quelques mètres autour de la position réelle :
  // un point n'est gardé que s'il s'éloigne du précédent de plus que la précision annoncée.
  addPoint(point, { save, accuracy = 0 }) {
    const last = this.track[this.track.length - 1]
    this.position = point
    if (last && haversine(last, point) < Math.max(MIN_STEP_M, accuracy)) return
    this.track.push(point)
    if (save) this.pending.push(point)
    this.tracker.update(point)
  }

  onPositionError() {
    this.setBanner("locate", "Position introuvable", "Activez la localisation pour être guidé le long de la boucle.")
  }

  // --- Affichage ---

  render() {
    const t = this.tracker
    this.doneLayer.clearLayers()
    t.doneLines().forEach((line) => {
      L.polyline(line.map(([lng, lat]) => [lat, lng]), { color: PETROL, weight: 6, opacity: 1, lineJoin: "round" }).addTo(this.doneLayer)
    })

    if (this.position) {
      const latLng = [this.position[1], this.position[0]]
      this.halo.setLatLng(latLng).addTo(this.map)
      this.me.setLatLng(latLng).addTo(this.map)
      this.me.bringToFront()
    }

    this.percentTarget.textContent = `${t.percent} %`
    this.progressTarget.setAttribute("aria-valuenow", t.percent)
    this.progressBarTarget.style.width = `${t.percent}%`
    this.walkedTarget.textContent = formatKm(pathLength(this.track))
    this.remainingTarget.textContent = formatKm(t.remaining)
    const eta = new Date(Date.now() + (t.remaining / this.speedValue) * 1000)
    this.etaTarget.textContent = eta.toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" })

    this.renderBanner()
  }

  renderBanner() {
    const t = this.tracker
    if (!this.position) return

    if (t.offRoute) {
      const rejoin = t.rejoin(this.position)
      const where = rejoin ? `à ${formatDistance(rejoin.distance)}, ${DIRECTIONS[Math.round(rejoin.bearing / 45) % 8]}` : ""
      this.setBanner("locate", "Hors de la boucle", `Rejoignez le tracé orange ${where}`.trim())
      return
    }

    const next = t.nextStep()
    if (!next) {
      this.setBanner("straight", "Suivez le tracé orange", t.percent >= 98 ? "Vous êtes de retour au départ." : "")
    } else if (next.step.type === 10) {
      this.setBanner("goal", formatDistance(next.distance), "Retour au point de départ")
    } else {
      this.setBanner(ARROW_BY_TYPE[next.step.type] || "straight", formatDistance(next.distance), next.step.instruction)
    }
  }

  setBanner(arrow, title, detail) {
    this.bannerIconTarget.innerHTML =
      `<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ARROWS[arrow]}</svg>`
    this.bannerTitleTarget.textContent = title
    this.bannerDetailTarget.textContent = detail
  }

  // --- Enregistrement du tracé ---

  async sync() {
    if (!this.pending.length) return
    const points = this.pending.splice(0)
    try {
      const response = await fetch(this.trackUrlValue, {
        method: "PATCH",
        keepalive: true,
        headers: { "Content-Type": "application/json", Accept: "application/json",
                   "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content },
        body: JSON.stringify({ points, detoured: this.tracker.detoured })
      })
      if (!response.ok) throw new Error(response.status)
    } catch {
      this.pending.unshift(...points) // réessayé au prochain envoi
    }
  }

  // « Terminer » : les positions pas encore envoyées partent avec le formulaire
  // (le serveur ignore celles qu'il aurait déjà reçues).
  beforeFinish() {
    this.trackFieldTarget.value = JSON.stringify({ points: this.pending, detoured: this.tracker.detoured })
  }

  afterFinish(event) {
    if (event.detail.success) this.pending = []
  }

  // Garde l'écran allumé pendant la balade, si le navigateur le permet (Screen Wake Lock API).
  async keepScreenOn() {
    if (!("wakeLock" in navigator)) return
    this.onVisible = () => { if (document.visibilityState === "visible") this.requestWakeLock() }
    document.addEventListener("visibilitychange", this.onVisible)
    this.requestWakeLock()
  }

  async requestWakeLock() {
    try { this.wakeLock = await navigator.wakeLock.request("screen") } catch { /* refusé : sans effet */ }
  }
}

// 1530 → « 1,5 km »
function formatKm(meters) {
  return `${(meters / 1000).toLocaleString("fr-FR", { maximumFractionDigits: 1 })} km`
}

// 123 → « 120 m » ; 1530 → « 1,5 km »
function formatDistance(meters) {
  return meters < 1000 ? `${Math.max(10, Math.round(meters / 10) * 10)} m` : formatKm(meters)
}
