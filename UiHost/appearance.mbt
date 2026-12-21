///|
/// The app's appearance preference (Component Authoring Spec v11 §0.4).
///
/// A session's appearance has exactly two inputs: the system appearance the
/// host reports (`UiHostSession::set_dark_mode`, the device hub's color
/// scheme) and this preference (`UiHostSession::set_appearance`). The
/// effective appearance (`is_dark_mode`) is derived from both and kept once,
/// on the session; hosts only apply it (`__dark_mode`) and never write it back.
#derive(Eq, Debug)
pub(all) enum Appearance {
  /// Follow the system appearance (the default).
  System
  Light
  Dark
}

///|
/// The effective dark flag for `pref` given the system appearance.
pub fn Appearance::resolve(self : Appearance, system_dark : Bool) -> Bool {
  match self {
    System => system_dark
    Light => false
    Dark => true
  }
}

///|
/// `Light` / `Dark` for an explicit app choice.
pub fn Appearance::of_dark(dark : Bool) -> Appearance {
  if dark {
    Dark
  } else {
    Light
  }
}
