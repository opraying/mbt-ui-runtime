///|
/// `current_color` on a drawn view (`ui:custom:canvas`): its `batch` is shown
/// in the colour of the text around it, as `currentColor` is on the web. An
/// icon then follows a dark theme, a pressed button or a disabled row by
/// itself, and hosts have nothing to do for it.
fn[Node] shown_batch(live : HostNode[Node], bytes : Bytes) -> Bytes {
  match live.current_color {
    Some(c) =>
      @UiCanvas.draw_batch_recolor(
        bytes,
        c.r().to_double() / 255.0,
        c.g().to_double() / 255.0,
        c.b().to_double() / 255.0,
        a=c.a().to_double() / 255.0,
      )
    None => bytes
  }
}

///|
/// Hand a prop to the custom view it belongs to.
fn[Node] set_custom_view_prop(
  spec : @UiHostCore.HostCustomViewSpec[Node],
  live : HostNode[Node],
  prop : @UiHostCore.HostProp,
) -> Unit {
  let prop = match prop {
    CustomProp("batch", Bytes(bytes)) =>
      @UiHostCore.HostProp::CustomProp("batch", Bytes(shown_batch(live, bytes)))
    _ => prop
  }
  (spec.set_prop)(live.node, prop)
}

///|
fn[Node] sync_current_color(
  host : @HostDriverCore.HostOps[Node],
  live : HostNode[Node],
  visuals : @FabricStyle.NodeVisuals,
) -> Unit {
  guard live.kind is Custom(name) && follows_text_color(live) else { return }
  // Without a colour of its own or from around it, it stays as it was drawn.
  let color = if visuals.text.color_explicit || visuals.text.color.a() > 0 {
    Some(visuals.text.color)
  } else {
    None
  }
  if color == live.current_color {
    return
  }
  live.current_color = color
  if live.props.get("custom:batch") is Some(CustomProp(_, Bytes(bytes))) &&
    host.custom_views.get(name) is Some(spec) {
    (spec.set_prop)(
      live.node,
      CustomProp("batch", Bytes(shown_batch(live, bytes))),
    )
  }
}

///|
fn[Node] apply_node_visuals(
  host : @HostDriverCore.HostOps[Node],
  live : HostNode[Node],
  visuals : @FabricStyle.NodeVisuals,
  patch : @FabricStyle.VisualPatch,
) -> Unit {
  (host.apply_visuals)(live.node, visuals, patch)
  sync_current_color(host, live, visuals)
}

///|
/// Shows the looks of text without a class of its own.
fn[Node] shows_text_looks(live : HostNode[Node]) -> Bool {
  match live.kind {
    Label | Paragraph | Heading(_) => true
    Custom(_) => follows_text_color(live)
    _ => false
  }
}

///|
fn[Node] follows_text_color(live : HostNode[Node]) -> Bool {
  live.kind is Custom(_) &&
  live.props.get("custom:current_color") is Some(CustomProp(_, Bool(true)))
}

///|
/// Where nothing around a drawing sets a text colour, it takes the foreground of
/// the theme, as text without one is shown. Drawn once for a light theme, it
/// would not be seen in a dark one.
fn[Node] with_ink(
  live : HostNode[Node],
  engine : @FabricStyle.StyleEngine,
  inherited : @FabricStyle.InheritedContext,
) -> @FabricStyle.InheritedContext {
  if inherited.text_color.a() > 0 || !follows_text_color(live) {
    return inherited
  }
  {
    ..inherited,
    text_color: engine.resolve(class_str="text-foreground", inherited~).visuals.text.color,
  }
}
