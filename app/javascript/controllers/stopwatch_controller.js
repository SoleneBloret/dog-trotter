import { Controller } from "@hotwired/stimulus"

// Chronomètre de la balade en cours, calculé depuis started_at (h:mm:ss).
export default class extends Controller {
  static values = { startedAt: String }

  connect() {
    this.tick()
    this.timer = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    const seconds = Math.max(0, Math.floor((Date.now() - Date.parse(this.startedAtValue)) / 1000))
    const h = Math.floor(seconds / 3600)
    const m = String(Math.floor(seconds / 60) % 60).padStart(2, "0")
    const s = String(seconds % 60).padStart(2, "0")
    this.element.textContent = h > 0 ? `${h}:${m}:${s}` : `${m}:${s}`
  }
}
