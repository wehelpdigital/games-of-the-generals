"""Writes the store kits' product and price files from the cosmetics catalog, so they stay in step
with the game.

The catalog is the client's (core/cosmetics/CosmeticCatalog.gd, price_cents), exported by
tests/ShopShots.tscn -- --catalog to the web repo's docs/cosmetics_catalog.json; the server prices
from the same numbers (docs/monetization.md, config/store.php). Real money buys cosmetics ($1 to $5)
and No Ads ($1, Google Play only); credits and powerups are never sold for money.

    python tools/store/build_pricing.py [--catalog ../games-of-the-generals-web/docs/cosmetics_catalog.json]

Writes:
  store_kits/shared/pricing/cosmetic_prices.csv            every cosmetic, its USD price and its tier product
  store_kits/google_play/in_app_products/products.csv      the six one-time products (a checklist, not an import file)
  store_kits/google_play/in_app_products/one_time_products.json   the same as Play Developer API OneTimeProduct resources
  store_kits/google_play/in_app_products/item_tier_map.json       cosmetic -> product id
  store_kits/steam/pricing/cosmetics_usd.json              every paid cosmetic as the server sends it to Steam
  store_kits/app_store/in_app_purchases/in_app_purchases.json and .csv   the matching App Store products
"""

import argparse
import csv
import json
import os
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KITS = os.path.join(ROOT, "store_kits")
DEFAULT_CATALOG = os.path.join(os.path.dirname(ROOT), "games-of-the-generals-web", "docs", "cosmetics_catalog.json")
PACKAGE = "com.dragonscalegames.salpakan"

# config/store.php -> products, and core/Store.gd (TIERS, REMOVE_ADS).
TIERS = {
    "item_tier_1": {"cents": 100, "steam_item": 1},
    "item_tier_2": {"cents": 200, "steam_item": 2},
    "item_tier_3": {"cents": 300, "steam_item": 3},
    "item_tier_4": {"cents": 400, "steam_item": 4},
    "item_tier_5": {"cents": 500, "steam_item": 5},
}
REMOVE_ADS = {"cents": 100}

# Store copy for each product. Play: title up to 55 characters (25 shows everywhere), description up
# to 200. App Store: display name 2-30 characters, description up to 45, reference name up to 64.
PRODUCT_TEXT = {
    "item_tier_1": ("Shop item, tier 1", "Unlocks the cosmetic you picked in the shop (a $1 item). Looks only: it never changes a match."),
    "item_tier_2": ("Shop item, tier 2", "Unlocks the cosmetic you picked in the shop (a $2 item). Looks only: it never changes a match."),
    "item_tier_3": ("Shop item, tier 3", "Unlocks the cosmetic you picked in the shop (a $3 item). Looks only: it never changes a match."),
    "item_tier_4": ("Shop item, tier 4", "Unlocks the cosmetic you picked in the shop (a $4 item). Looks only: it never changes a match."),
    "item_tier_5": ("Shop item, tier 5", "Unlocks the cosmetic or Featured Board you picked in the shop (a $5 item). Looks only: it never changes a match."),
    "remove_ads": ("No Ads", "Removes the ads (after games and when the app opens), for good, on this account."),
}
APPLE_TEXT = {
    "item_tier_1": ("Cosmetic, tier 1", "Unlocks the cosmetic you chose"),
    "item_tier_2": ("Cosmetic, tier 2", "Unlocks the cosmetic you chose"),
    "item_tier_3": ("Cosmetic, tier 3", "Unlocks the cosmetic you chose"),
    "item_tier_4": ("Cosmetic, tier 4", "Unlocks the cosmetic you chose"),
    "item_tier_5": ("Cosmetic, tier 5", "Unlocks the cosmetic or set you chose"),
}
# The server's global slug for an item (FeaturedBoards.server_slug): boards and chips are global.
GLOBAL_SLUG_CATEGORIES = ["board", "chip"]


def tier_for(cents):
    for product, info in TIERS.items():
        if info["cents"] == cents:
            return product
    return ""


def money(cents, currency="USD"):
    return {"currencyCode": currency, "units": str(cents // 100), "nanos": (cents % 100) * 10_000_000}


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(f"  {os.path.relpath(path, ROOT)}  {os.path.getsize(path) // 1024} KB")


def write_csv(path, header, rows):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(header)
        w.writerows(rows)
    print(f"  {os.path.relpath(path, ROOT)}  {len(rows)} rows")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--catalog", default=DEFAULT_CATALOG)
    args = ap.parse_args()
    with open(args.catalog, encoding="utf-8") as f:
        catalog = json.load(f)

    items = []
    for category, block in sorted(catalog.items()):
        for slug, info in sorted(block["items"].items()):
            if info.get("retired"):
                continue  # No longer sold (owners keep it): no store product.
            cents = int(info.get("price_cents", 0))
            server = slug if category in GLOBAL_SLUG_CATEGORIES or category == "bundle" else f"{category}.{slug}"
            items.append({"category": category, "category_label": block.get("label", category), "slug": slug,
                          "server_slug": server, "name": info["name"], "rarity": info.get("rarity", ""),
                          "collection": info.get("collection", ""), "season": info.get("season", ""),
                          "price_cents": cents, "product_id": tier_for(cents)})
    paid = [i for i in items if i["price_cents"] > 0]
    unknown = [i for i in paid if not i["product_id"]]
    if unknown:
        raise SystemExit(f"{len(unknown)} items have a price no tier sells, e.g. {unknown[0]}")
    counts = Counter(i["price_cents"] for i in items)
    print(f"{len(items)} cosmetics: " + ", ".join(f"{'$' + str(c // 100) if c else 'free'}: {n}" for c, n in sorted(counts.items())))
    source = os.path.relpath(args.catalog, ROOT).replace("\\", "/")

    print("shared/")
    write_csv(os.path.join(KITS, "shared", "pricing", "cosmetic_prices.csv"),
              ["category", "slug", "server_slug", "name", "rarity", "collection", "season", "price_usd", "product_id"],
              [[i["category"], i["slug"], i["server_slug"], i["name"], i["rarity"], i["collection"], i["season"],
                f"{i['price_cents'] / 100:.2f}", i["product_id"] or "free"] for i in items])

    print("google_play/")
    gp = os.path.join(KITS, "google_play", "in_app_products")
    rows = []
    for product, info in TIERS.items():
        title, desc = PRODUCT_TEXT[product]
        sells = sum(1 for i in paid if i["product_id"] == product)
        rows.append([product, "consumable (the app consumes it after the server grants the item)", title, desc,
                     f"{info['cents'] / 100:.2f}", f"{sells} cosmetics"])
    title, desc = PRODUCT_TEXT["remove_ads"]
    rows.append(["remove_ads", "non-consumable (the app acknowledges it; restorable)", title, desc,
                 f"{REMOVE_ADS['cents'] / 100:.2f}", "No Ads (Android only)"])
    write_csv(os.path.join(gp, "products.csv"), ["product_id", "kind", "title", "description", "price_usd", "sells"], rows)
    resources = []
    for product, cents in [(p, TIERS[p]["cents"]) for p in TIERS] + [("remove_ads", REMOVE_ADS["cents"])]:
        title, desc = PRODUCT_TEXT[product]
        resources.append({
            "packageName": PACKAGE,
            "productId": product,
            "listings": [{"languageCode": "en-US", "title": title, "description": desc}],
            "purchaseOptions": [{
                "purchaseOptionId": "buy",
                "buyOption": {"legacyCompatible": True, "multiQuantityEnabled": False},
                "regionalPricingAndAvailabilityConfigs": [
                    {"regionCode": "US", "price": money(cents), "availability": "AVAILABLE"}],
                "newRegionsConfig": {"usdPrice": money(cents), "eurPrice": money(cents, "EUR"), "availability": "AVAILABLE"},
            }],
        })
    write(os.path.join(gp, "one_time_products.json"), json.dumps({
        "_about": ("The game's one-time products as Google Play Developer API OneTimeProduct resources "
                   "(monetization.onetimeproducts: patch one with allowMissing=true, or batchUpdate). Play Console "
                   "no longer imports CSV (removed 19 May 2025). Only the US price is set: let Play Console fill in "
                   "the other countries from it (Bulk edit pricing), and check the EUR price for new regions. "
                   f"Generated by tools/store/build_pricing.py from {source}."),
        "oneTimeProducts": resources}, indent=2, ensure_ascii=False) + "\n")
    write(os.path.join(gp, "item_tier_map.json"), json.dumps({
        "_about": ("Which Play product pays for each paid cosmetic (the server picks it when it opens the order: "
                   f"POST /api/store/orders). Generated by tools/store/build_pricing.py from {source}."),
        "products": {p: {"price_usd": TIERS[p]["cents"] / 100, "items": sum(1 for i in paid if i["product_id"] == p)} for p in TIERS},
        "items": {f"{i['category']}/{i['slug']}": i["product_id"] for i in paid}}, indent=1, ensure_ascii=False) + "\n")

    print("steam/")
    st = os.path.join(KITS, "steam", "pricing")
    write(os.path.join(st, "cosmetics_usd.json"), json.dumps({
        "_about": ("Every paid cosmetic as the server sells it through Steam's in-game purchases (ISteamMicroTxn "
                   "InitTxn: itemid = the tier's steam_item, amount = price_cents, currency USD, description = the "
                   "item's name). Nothing is set up per item in Steamworks; Steam shows the player's own currency, "
                   "converted from USD. No Ads is never sold on Steam (no ads there). Admins can override a price "
                   f"in Admin > Shop. Generated by tools/store/build_pricing.py from {source}."),
        "currency": "USD",
        "tiers": {p: {"steam_item": TIERS[p]["steam_item"], "price_cents": TIERS[p]["cents"]} for p in TIERS},
        "items": [{"category": i["category"], "slug": i["slug"], "server_slug": i["server_slug"], "name": i["name"],
                   "rarity": i["rarity"], "price_cents": i["price_cents"], "steam_item": TIERS[i["product_id"]]["steam_item"]}
                  for i in paid]}, indent=1, ensure_ascii=False) + "\n")

    print("app_store/")
    ap_dir = os.path.join(KITS, "app_store", "in_app_purchases")
    apple = []
    for product, info in TIERS.items():
        name, desc = APPLE_TEXT[product]
        apple.append({"product_id": product, "reference_name": f"Cosmetic tier {product[-1]} (${info['cents'] // 100})",
                      "type": "Consumable", "price_usd": info["cents"] / 100, "display_name": name, "description": desc,
                      "family_sharing": False})
    write(os.path.join(ap_dir, "in_app_purchases.json"), json.dumps({
        "_about": ("Proposed App Store in-app purchases for the iOS app (not built yet): the same five price tiers the "
                   "Android app sells, same product ids, so the server's order flow carries over. No Ads is left out "
                   "until the iOS app shows ads. See store_kits/app_store/README.md (review notes on consumables). "
                   f"Generated by tools/store/build_pricing.py from {source}."),
        "products": apple}, indent=2, ensure_ascii=False) + "\n")
    write_csv(os.path.join(ap_dir, "in_app_purchases.csv"),
              ["product_id", "reference_name", "type", "price_usd", "display_name", "description"],
              [[a["product_id"], a["reference_name"], a["type"], f"{a['price_usd']:.2f}", a["display_name"], a["description"]] for a in apple])


if __name__ == "__main__":
    main()
