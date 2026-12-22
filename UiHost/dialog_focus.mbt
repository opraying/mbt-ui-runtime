///|
fn[Node] is_attached(self : UiHostSession[Node], live : HostNode[Node]) -> Bool {
  if live.disposed {
    return false
  }
  let mut cur = live
  while cur.parent is Some(p) {
    cur = p
  }
  cur.id == self.root_id()
}

///|
/// Whether `live` is inside a layer that covers the window. A panel in a
/// popover, or one laid out in the page, does not take over the keyboard.
fn[Node] in_window_layer(live : HostNode[Node]) -> Bool {
  let mut cur = Some(live)
  while cur is Some(n) {
    if n.kind == Popover {
      return false
    }
    if n.fixed_root {
      return true
    }
    cur = n.parent
  }
  false
}

///|
fn[Node] is_within(live : HostNode[Node], root : HostNode[Node]) -> Bool {
  let mut cur = Some(live)
  while cur is Some(n) {
    if n.id == root.id {
      return true
    }
    cur = n.parent
  }
  false
}

///|
fn[Node] first_text_input(root : HostNode[Node]) -> HostNode[Node]? {
  let stack = [root]
  while stack.pop() is Some(n) {
    if n.committed_visuals is Some(v) && v.view.hidden {
      continue
    }
    if n.kind is (TextField | SearchField) && !node_is_disabled(n) {
      return Some(n)
    }
    for i = n.children.length() - 1; i >= 0; i = i - 1 {
      stack.push(n.children[i])
    }
  }
  None
}

///|
/// The keyboard follows the dialogs. One that opens takes it: its first text
/// input gets the focus, and without one nothing behind it keeps typing. One
/// that closes gives it back to what had it. An `autofocus` in the same batch
/// decides instead.
fn[Node] UiHostSession::settle_dialog_focus(self : UiHostSession[Node]) -> Unit {
  let mut back : HostNode[Node]? = None
  for i = self.dialog_focus.length() - 1; i >= 0; i = i - 1 {
    let (panel, before) = self.dialog_focus[i]
    if !is_attached(self, panel) {
      ignore(self.dialog_focus.remove(i))
      if before is Some(b) && is_attached(self, b) {
        back = before
      }
    }
  }
  if back is Some(b) &&
    self.active_focused.val is None &&
    self.pending_autofocus is None &&
    (
      self.dialog_focus.is_empty() ||
      is_within(b, self.dialog_focus[self.dialog_focus.length() - 1].0)
    ) {
    ignore(self.run_host_effect_on_live("native_focus", Some(b), ""))
  }
  if self.pending_dialogs.is_empty() {
    return
  }
  let opened = self.pending_dialogs.copy()
  self.pending_dialogs.clear()
  for panel in opened {
    if !is_attached(self, panel) ||
      !in_window_layer(panel) ||
      self.dialog_focus.iter().any(d => d.0.id == panel.id) {
      continue
    }
    let before = self.active_focused.val
    if before is Some(b) && is_within(b, panel) {
      self.dialog_focus.push((panel, None))
      continue
    }
    self.dialog_focus.push((panel, before))
    if self.pending_autofocus is Some(a) && is_within(a, panel) {
      continue
    }
    match first_text_input(panel) {
      Some(field) =>
        ignore(self.run_host_effect_on_live("native_focus", Some(field), ""))
      None => if before is Some(b) { self.blur_host_node(b) }
    }
  }
}
