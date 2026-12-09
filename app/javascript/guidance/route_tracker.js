// Suit l'avancée sur la boucle à partir des positions GPS, sans dépendance (testable sous Node).
//
// - progress : distance (m) le long de la boucle jusqu'au dernier point atteint.
// - intervals : portions de la boucle effectivement suivies, [[début, fin], …] en mètres ;
//   une portion sautée par un détour reste « à faire » (orange).
// - detours : tracés hors de la boucle, [[[lng, lat], …], …], du point de sortie au point de retour.
export const ON_ROUTE_M = 25      // distance max à la boucle pour être « dessus » (précision GPS)
const BACK_TOLERANCE_M = 40       // recul toléré sur la boucle (bruit GPS)
const LOOK_AHEAD_M = 200          // avance max d'une position à la suivante sur la boucle
const REJOIN_BACK_M = 200         // en détour, on peut rejoindre un peu en arrière

export class RouteTracker {
  // coordinates : [[lng, lat], …] de la boucle (GeoJSON) ; steps : étapes openrouteservice.
  constructor(coordinates, steps = []) {
    this.coords = coordinates
    const [lng0, lat0] = coordinates[0]
    this.kx = 111320 * Math.cos(lat0 * Math.PI / 180)
    this.ky = 110540
    this.origin = [lng0, lat0]
    this.xy = coordinates.map((c) => this.toXY(c))
    this.cum = [0]
    for (let i = 1; i < this.xy.length; i++) this.cum.push(this.cum[i - 1] + dist(this.xy[i - 1], this.xy[i]))
    this.total = this.cum[this.cum.length - 1]
    this.steps = steps
      .filter((s) => Array.isArray(s.way_points))
      .map((s) => ({ ...s, at: this.cum[Math.min(s.way_points[0], this.cum.length - 1)] }))
    this.progress = 0
    this.intervals = [[0, 0]]
    this.detours = []
    this.offRoute = false
    this.detoured = false
  }

  toXY([lng, lat]) { return [(lng - this.origin[0]) * this.kx, (lat - this.origin[1]) * this.ky] }
  toLngLat([x, y]) { return [x / this.kx + this.origin[0], y / this.ky + this.origin[1]] }

  // Point de la boucle le plus proche de p ([lng, lat]) parmi les distances [from, to].
  nearest(p, from = 0, to = this.total) {
    const q = this.toXY(p)
    let best = null
    for (let i = 0; i < this.xy.length - 1; i++) {
      if (this.cum[i + 1] < from || this.cum[i] > to) continue
      const a = this.xy[i], b = this.xy[i + 1]
      const len = this.cum[i + 1] - this.cum[i]
      let t = len ? ((q[0] - a[0]) * (b[0] - a[0]) + (q[1] - a[1]) * (b[1] - a[1])) / (len * len) : 0
      t = Math.max(0, Math.min(1, t))
      const along = this.cum[i] + t * len
      if (along < from || along > to) continue
      const proj = [a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])]
      const d = dist(q, proj)
      if (!best || d < best.distance) best = { distance: d, along, point: this.toLngLat(proj) }
    }
    return best
  }

  // Nouvelle position GPS [lng, lat].
  update(p) {
    if (!this.offRoute) {
      const hit = this.nearest(p, this.progress - BACK_TOLERANCE_M, this.progress + LOOK_AHEAD_M)
      if (hit && hit.distance <= ON_ROUTE_M) {
        this.advance(hit.along)
      } else {
        // Sortie de la boucle : le détour part du dernier point atteint.
        this.offRoute = true
        this.detoured = true
        this.detours.push([this.pointAt(this.progress), p])
      }
    } else {
      const hit = this.nearest(p, this.progress - REJOIN_BACK_M, this.total)
      const detour = this.detours[this.detours.length - 1]
      if (hit && hit.distance <= ON_ROUTE_M) {
        // Retour sur la boucle : le petrol reprend à partir du point rejoint.
        detour.push(hit.point)
        this.offRoute = false
        this.progress = Math.max(this.progress, hit.along)
        this.intervals.push([hit.along, hit.along])
      } else {
        detour.push(p)
      }
    }
    return this
  }

  advance(along) {
    if (along <= this.progress) return
    this.progress = along
    this.intervals[this.intervals.length - 1][1] = along
  }

  // Portion de la boucle entre deux distances, en [[lng, lat], …].
  slice(from, to) {
    if (to <= from) return []
    const out = [this.pointAt(from)]
    for (let i = 0; i < this.coords.length; i++) if (this.cum[i] > from && this.cum[i] < to) out.push(this.coords[i])
    out.push(this.pointAt(to))
    return out
  }

  pointAt(along) {
    const d = Math.max(0, Math.min(this.total, along))
    let i = 0
    while (i < this.cum.length - 2 && this.cum[i + 1] < d) i++
    const len = this.cum[i + 1] - this.cum[i]
    const t = len ? (d - this.cum[i]) / len : 0
    const a = this.xy[i], b = this.xy[i + 1]
    return this.toLngLat([a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])])
  }

  // Lignes petrol à dessiner : portions suivies + détours.
  doneLines() {
    return [...this.intervals.filter(([a, b]) => b > a).map(([a, b]) => this.slice(a, b)), ...this.detours]
  }

  get remaining() { return Math.max(0, this.total - this.progress) }
  get percent() { return this.total ? Math.round(this.progress / this.total * 100) : 0 }

  // Prochaine étape après la position actuelle : { step, distance } ou null.
  nextStep() {
    const step = this.steps.find((s) => s.at > this.progress + 5 && s.type !== 11)
    return step ? { step, distance: step.at - this.progress } : null
  }

  // En détour : où rejoindre la boucle ({ distance, bearing en degrés depuis le nord }).
  rejoin(p) {
    const hit = this.nearest(p, this.progress - REJOIN_BACK_M, this.total)
    if (!hit) return null
    const q = this.toXY(p), r = this.toXY(hit.point)
    const bearing = (Math.atan2(r[0] - q[0], r[1] - q[1]) * 180 / Math.PI + 360) % 360
    return { distance: hit.distance, bearing }
  }
}

function dist(a, b) { return Math.hypot(a[0] - b[0], a[1] - b[1]) }

// Longueur réelle d'un tracé [[lng, lat], …] (haversine), en mètres.
export function pathLength(points) {
  let total = 0
  for (let i = 1; i < points.length; i++) total += haversine(points[i - 1], points[i])
  return total
}

export function haversine([lng1, lat1], [lng2, lat2]) {
  const r = Math.PI / 180
  const h = Math.sin((lat2 - lat1) * r / 2) ** 2 + Math.cos(lat1 * r) * Math.cos(lat2 * r) * Math.sin((lng2 - lng1) * r / 2) ** 2
  return 2 * 6371000 * Math.asin(Math.sqrt(h))
}
