## 13.5.19

- Menus: a right-click menu opened from a list (the game builds it through Blizzard_Menu's Compositor,
  MenuProxyTemplate) gave "Use of function 'CreateTexture' is disallowed" (Compositor.lua:256, from PaintPanel): the
  compositor wraps the frame so that even looking up CreateTexture, CreateFontString and the like on it is an error.
  Such a menu (its `isMenuProxy` mark, or a metatable whose __index is a function) is now painted on a frame of ours
  behind its entries, and only its own art regions are dimmed.
- Starcut portraits: the 3D model sat in a square half the diamond across (S/4 in from each edge). The game can't cut
  a model to a diamond, so it now fills the largest square that fits in it (S/sqrt(2) across), 41% more of it.
