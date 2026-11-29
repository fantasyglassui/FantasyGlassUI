## 13.5.7

- Prices: WoW: Forever's `GetRealmName()` is an empty string for every character, and the price store's
  auction house key needs a realm, so no price was ever kept (tooltips, Sell now / Hold, Scan prices, gold
  ideas at the auction house all came up empty). An empty name now uses `GetNormalizedRealmName()`, or the
  stand-in "this realm": one house per faction. A hidden realm name or a neutral character still has none.
- Auction house: Scan prices and Worth selling sit outside the window's right edge, level with its bottom
  (13.5.6 put them under it, where Auctionator's tabs run along the bottom edge and covered Scan prices).
