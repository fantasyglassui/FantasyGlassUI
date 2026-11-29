## 13.5.18

- Minimap: new mail gave a Lua error in the game's Minimap.lua:520 ("attempt to call a nil value"). The game's mail
  icon (and the crafting orders icon) asks its parent to lay its icons out again (`self:GetParent():Layout()`, on
  UPDATE_PENDING_MAIL); we move those icons onto our own strip under the minimap, which had no Layout. It has one
  now, which does nothing: the strip places its icons itself.
