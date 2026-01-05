// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//
// If you have dependencies that try to import CSS, esbuild will generate a separate `app.css` file.
// To load it, simply add a second `<link>` to your `root.html.heex` file.

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/very_avocado"
import topbar from "../vendor/topbar"

let Hooks = {}

Hooks.SignaturePad = {
  mounted() {
    this.canvas = this.el.querySelector(this.el.dataset.canvas)
    this.nameEl = document.querySelector(this.el.dataset.name)
    this.phoneEl = document.querySelector(this.el.dataset.phone)
    this.notesEl = document.querySelector(this.el.dataset.notes)

    this.ctx = this.canvas.getContext("2d")
    this.ctx.lineWidth = 3
    this.ctx.lineCap = "round"
    this.ctx.lineJoin = "round"
    this.ctx.strokeStyle = "#2F3E2F"

    this.drawing = false
    this.last = null
    this.hasInk = false

    const pos = (e) => {
      const rect = this.canvas.getBoundingClientRect()
      const p = (e.touches && e.touches[0]) ? e.touches[0] : e
      return {
        x: (p.clientX - rect.left) * (this.canvas.width / rect.width),
        y: (p.clientY - rect.top) * (this.canvas.height / rect.height)
      }
    }

    this.onStart = (e) => {
      this.drawing = true
      this.hasInk = true
      this.last = pos(e)
    }

    this.onMove = (e) => {
      if (!this.drawing) return
      e.preventDefault()
      const p = pos(e)
      this.ctx.beginPath()
      this.ctx.moveTo(this.last.x, this.last.y)
      this.ctx.lineTo(p.x, p.y)
      this.ctx.stroke()
      this.last = p
    }

    this.onEnd = () => {
      this.drawing = false
      this.last = null
    }

    this.canvas.addEventListener("mousedown", this.onStart)
    this.canvas.addEventListener("mousemove", this.onMove)
    window.addEventListener("mouseup", this.onEnd)

    this.canvas.addEventListener("touchstart", this.onStart, {passive: false})
    this.canvas.addEventListener("touchmove", this.onMove, {passive: false})
    this.canvas.addEventListener("touchend", this.onEnd)

    window.addEventListener("va:sig-clear", () => this.clear())
    window.addEventListener("va:sig-save", () => this.save())

    this.handleEvent("sig:print", () => window.print())
  },

  clear() {
    this.ctx.clearRect(0, 0, this.canvas.width, this.canvas.height)
    this.hasInk = false
  },

  save() {
    if (!this.hasInk) {
      this.pushEvent("delivery:save", {
        receiver: {name: "", phone: "", notes: ""},
        signature: ""
      })
      return
    }

    const receiver = {
      name: (this.nameEl?.value || "").trim(),
      phone: (this.phoneEl?.value || "").trim(),
      notes: (this.notesEl?.value || "").trim()
    }

    const signature = this.canvas.toDataURL("image/png")
    this.pushEvent("delivery:save", {receiver, signature})
  }
}

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: {...colocatedHooks},
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

// The lines below enable quality of life phoenix_live_reload
// development features:
//
//     1. stream server logs to the browser console
//     2. click on elements to jump to their definitions in your code editor
//
if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    // Enable server log streaming to client.
    // Disable with reloader.disableServerLogs()
    reloader.enableServerLogs()

    // Open configured PLUG_EDITOR at file:line of the clicked element's HEEx component
    //
    //   * click with "c" key pressed to open at caller location
    //   * click with "d" key pressed to open at function component definition location
    let keyDown
    window.addEventListener("keydown", e => keyDown = e.key)
    window.addEventListener("keyup", _e => keyDown = null)
    window.addEventListener("click", e => {
      if(keyDown === "c"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtCaller(e.target)
      } else if(keyDown === "d"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtDef(e.target)
      }
    }, true)

    window.liveReloader = reloader
  })
}

