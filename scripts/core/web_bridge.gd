class_name WebBridge
extends RefCounted
## Browser-only helpers: Back gesture and PWA updates. Does nothing outside the web build.
## Godot's service worker serves the cached build first and keeps a new build "waiting" until the page
## sends it "update"; we look for a waiting worker at start and let the player switch with one tap.

const WATCH_JS := """
window.hollowUpdate = window.hollowUpdate || {ready: false};
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.getRegistration().then((r) => {
    if (!r) return;
    const watch = (w) => {
      if (!w) return;
      const done = () => {
        if (w.state === 'installed' && navigator.serviceWorker.controller) window.hollowUpdate.ready = true;
      };
      done();
      w.addEventListener('statechange', done);
    };
    watch(r.waiting);
    r.addEventListener('updatefound', () => watch(r.installing));
    r.update();
  });
}
"""

const SWITCH_JS := """
navigator.serviceWorker.getRegistration().then((r) => {
  if (r && r.waiting) r.waiting.postMessage('update'); else location.reload();
});
"""

static var _back_cb: JavaScriptObject


## Keeps one extra history entry so the Back gesture lands in the game instead of leaving it.
static func hook_back(on_back: Callable) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("history.pushState({hollow: true}, '')")
	_back_cb = JavaScriptBridge.create_callback(
		func(_args: Array) -> void:
			JavaScriptBridge.eval("history.pushState({hollow: true}, '')")
			on_back.call()
	)
	JavaScriptBridge.get_interface("window").addEventListener("popstate", _back_cb)


static func watch_updates() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WATCH_JS)


static func update_ready() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("!!(window.hollowUpdate && window.hollowUpdate.ready)"))


## Switches to the new build (the page reloads; the save is on disk).
static func switch_to_update() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(SWITCH_JS)
