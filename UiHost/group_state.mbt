// `group` / `group/name` on an ancestor, `group-hover:` … on what is inside it.

///|
/// Set for any `group-*:` variant, also those no event drives (`group-checked:`).
const GROUP_USED : UInt32 = 0x80000000U

///|
/// The group names a class list declares and the ancestor states it reads.
fn scan_group_class(cls : String) -> (Array[String], UInt32) {
  let names : Array[String] = []
  let mut uses = 0U
  if !cls.contains("group") {
    return (names, uses)
  }
  for tok in cls.split(" ") {
    if tok == "group" {
      names.push("")
    } else if tok.strip_prefix("group/") is Some(name) {
      names.push(name.to_owned())
    } else if tok.contains("group-") {
      for part in tok.split(":") {
        guard part.strip_prefix("group-") is Some(rest) else { continue }
        let state = match rest.find("/") {
          Some(i) => rest[:i]
          None => rest
        }
        uses = uses |
          GROUP_USED |
          (match state {
            "hover" => @Tailwind.TW_STATE_HOVERED
            "active" => @Tailwind.TW_STATE_PRESSED
            "focus" => @Tailwind.TW_STATE_FOCUSED
            "focus-visible" => @Tailwind.TW_STATE_FOCUS_VISIBLE
            "focus-within" => @Tailwind.TW_STATE_FOCUS_WITHIN
            _ => 0U
          })
      }
    }
  }
  (names, uses)
}

///|
fn[Node] set_node_class(live : HostNode[Node], cls : String) -> Unit {
  live.class_name = cls
  let (names, uses) = scan_group_class(cls)
  if names != live.group_names {
    live.group_names = names
    live.group_changed = true
  }
  live.group_uses = uses
}

///|
/// States of the groups around `live`, the nearest of each name. `None` when
/// nothing is active, which keeps the resolve cacheable.
fn[Node] group_states_of(live : HostNode[Node]) -> Map[String, UInt32]? {
  if live.group_uses == 0U {
    return None
  }
  let out : Map[String, UInt32] = Map([])
  let mut any = false
  let mut cur = live.parent
  while cur is Some(p) {
    for name in p.group_names {
      if !out.contains(name) {
        out[name] = p.group_mask
        any = any || p.group_mask != 0U
      }
    }
    cur = p.parent
  }
  if any {
    Some(out)
  } else {
    None
  }
}

///|
/// Have the groups around `live` listen for the states `live` reads.
fn[Node] request_group_states(
  host : @HostDriverCore.HostOps[Node],
  style_state : StyleState[Node],
  ensure_listener : (HostNode[Node]) -> Unit,
  live : HostNode[Node],
) -> Unit {
  let wants = live.group_uses & GROUP_USED.lnot()
  if wants == 0U {
    return
  }
  let mut cur = live.parent
  while cur is Some(p) {
    if !p.group_names.is_empty() && (p.group_wants & wants) != wants {
      p.group_wants = p.group_wants | wants
      update_node_tracked_states(
        host,
        style_state,
        ensure_listener,
        p,
        p.tracked_states | wants,
      )
    }
    cur = p.parent
  }
}

///|
/// Record the states of a group and mark what reads them. Returns `true` when
/// they changed, so the caller walks the children.
fn[Node] sync_group_state(live : HostNode[Node], states : UInt32) -> Bool {
  if live.group_names.is_empty() && !live.group_changed {
    return false
  }
  let next = if live.group_names.is_empty() {
    0U
  } else if (states & @Tailwind.TW_STATE_DISABLED) != 0U {
    states & (@Tailwind.TW_STATE_HOVERED | @Tailwind.TW_STATE_PRESSED).lnot()
  } else {
    states
  }
  if next == live.group_mask && !live.group_changed {
    return false
  }
  live.group_mask = next
  live.group_changed = false
  for child in live.children {
    ignore(mark_group_readers(child))
  }
  true
}

///|
/// Flags stay inside the group: its own ancestors are already being walked.
fn[Node] mark_group_readers(live : HostNode[Node]) -> Bool {
  let mut inside = false
  for child in live.children {
    if mark_group_readers(child) {
      inside = true
    }
  }
  if inside {
    live.descendant_style_dirty = true
  }
  if live.group_uses != 0U {
    live.node_style_dirty = true
  }
  inside || live.group_uses != 0U
}
