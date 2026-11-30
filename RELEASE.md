## 13.5.22

- Secure item buttons: "bad argument #1 to '?' (Usage: C_Item.IsEquippableItem(itemInfo))" in SecureTemplates.lua:433
  from the Open all button. The game's secure "item" action, given a bag and slot ("2 8"), reads the slot's item link
  and hands it to C_Item.IsEquippableItem; once the slot has emptied (the box was opened, the button not yet
  refreshed) that is nil, an error on WoW Forever. Buttons given a bag and slot (ns:SecureRow) now run "/use bag slot",
  which does nothing on an empty slot; buttons given an item id keep the item action.
- Bags: the right-click on our bag window's slots was the same "item" action on "bag slot"; it is "/use bag slot"
  now (type2 = macro, macrotext2), which equips, uses or sells the same.
