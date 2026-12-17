///|
/// Tailwind's platform variants (`ios:` .. `web:`, `desktop:` / `mobile:`)
/// read the platform from `UiPlatform`, the single source of platform identity
/// (detection, refined by a host's `UiPlatform.set_info`). Tailwind and Fabric
/// sit below ui-core, so the session layer that uses all of them wires it up.
fn init {
  @Tailwind.set_platform_source(fn() {
    (@UiPlatform.os().name(), @UiPlatform.is_desktop())
  })
}
