# GPS-based LGU switching (NCR only): research notes

Status: research, 2026-12-02. Nothing built yet.

Goal: when the phone is inside an NCR city or municipality, the directory shows that LGU's
emergency numbers. Scope is the 17 NCR LGUs (16 cities plus Pateros). Everything outside NCR
keeps the current behaviour.

## Recommendation in one paragraph

Resolve the LGU on the phone, offline, from bundled barangay polygons, and never send the
location anywhere. Look up which barangay contains the GPS fix and read its city code (PSGC
`adm3_psgc`), instead of testing against city polygons. Bundle all 17 contact lists in the APK
so switching works without a network. Ask for location once per app open, in the foreground
only, and never let a missing or slow fix delay a call: show the last LGU immediately, keep a
manual LGU picker, and keep the national hotlines (911, 143, 136...) at the top of every list.

## Boundary data

The usable source is [faeldon/philippines-psgc-shapefiles] and its GeoJSON/TopoJSON build
[faeldon/philippines-json-maps] (build of 2026-11-07, PSGC 3Q 2026). Its geometry is OCHA's
COD-AB release of 2023-11-06 by NAMRIA and PSA, licensed CC BY-IGO, so the app's About screen
must credit NAMRIA, PSA and OCHA. The repackaging is MIT. OCHA describes COD-AB as indicative,
not official; the Local Government Bureau is the authority on boundaries.

What I checked on 2026-12-02, with a point-in-polygon script against the medium-resolution files:

| Test point | City polygons (level 3) | Barangay polygons (level 4) |
| --- | --- | --- |
| Brgy San Vicente, QC (UP BLISS area) | Quezon City | not tested |
| Pembo (EMBO) | **Makati** (wrong) | Pembo, Taguig |
| BGC High Street | **Makati** (wrong) | Post Proper Northside, Taguig |
| Ayala Avenue | Makati | Urdaneta, Makati |

The city-level shapes still draw Makati's pre-2023 extent, while the barangay table codes
Fort Bonifacio, Pembo, Comembo, Cembo, South Cembo, East Rembo, West Rembo, Pitogo, Rizal and
both Post Proper barangays under Taguig (`1381500000`). The Supreme Court decision giving
Taguig those areas is final, and in June 2025 the Court of Appeals dismissed Makati's last
motion asking for a separate boundary delineation. A Makati resident sent to Makati's EOC
from inside an EMBO barangay is the failure this feature must not have, so use barangay
polygons.

Size: all NCR barangay polygons at medium resolution are 17 GeoJSON files, about 1,014 KB
in total (low resolution saves almost nothing: 972 KB). Converting to TopoJSON or a quantized
binary format should shrink that further; not measured yet. Either way it is small next to the
47.3 MB v0.1.1 APK.

Simplified polygons leave slivers of gap and overlap along shared borders. When a fix lands in
no barangay, pick the nearest one; when it lands in two, prefer the one already selected.

Pateros has its own territorial case against Taguig. The dataset gives Pateros 1.6 km². Treat
Pateros as data that may change.

## Location on the phone

Android's own figures ([location permissions doc]): approximate location (granted through
`ACCESS_COARSE_LOCATION`, or chosen by the user on Android 12+) is accurate to about 3 km²;
precise is usually within about 50 m. NCR LGUs are small. In the dataset, Pateros is 1.6 km²
and San Juan 5.8 km², so approximate location can't tell them apart from their neighbours.
Quezon City (162 km²) is fine away from its edges.

So: declare both permissions, ask for precise, and work with approximate when that is all the
user grants. Under approximate, or whenever the fix's accuracy radius crosses an LGU border,
show the LGU it most likely is plus a one-tap switch to the neighbour.

Other constraints:

- Foreground only, one fix per app open. No `ACCESS_BACKGROUND_LOCATION`, no geofencing.
  Background location brings Play policy review and a scarier permission prompt for no benefit.
- Use the last known position first (instant), then refine with a fresh fix if it arrives
  within a few seconds. The directory renders before either.
- The app currently needs no permissions at all (see `docs/ANDROID-POLISH.md` §3). Adding
  location is the first runtime prompt it will show, so it should appear after the list is
  on screen, explained in one line, and denying it must leave the app fully usable.
- Play Store only: apps targeting Android 17 (API 37) whose location use is session-only must
  use the system location button, per the same doc. Sideloaded APKs aren't affected, but this
  matters if the app goes to Play.
- Plugin: `geolocator` covers permission, last-known position and accuracy. Point-in-polygon is
  about 20 lines of Dart (ray casting) and needs no package.

## What changes in this codebase

Backend:
- `Tenant` gets `psgc_code` (e.g. `1381300000` for Quezon City). One tenant per NCR LGU.
- A manifest for all 17 LGUs at once, e.g. `GET /api/v1/public/ncr/manifest`, since the app
  bundles them all.

App:
- Bundle the 17 contact lists in `seed_data.dart` (or an asset JSON) keyed by PSGC code;
  the `contacts.tenant_id` column already exists.
- Bundle the barangay polygons as an asset.
- Remember the selected LGU and whether the user picked it by hand. A manual pick wins over
  GPS until the user taps "use my location" again.
- National hotlines are stored once and shown in every LGU's list.

## The expensive part is the numbers, not the code

Today only Quezon City's list is verified. Sixteen more LGUs each need an EOC/DRRMO line,
police, fire, rescue and hospital numbers, checked by calling. Barangay halls are out of reach
at NCR scale (Manila alone has 897 barangays), but a few around a specific community can be
added by hand, like Brgy San Vicente for UP BLISS. The geometry already resolves to barangay,
so a barangay-hall row can appear only when the phone is inside that barangay.

## Open questions

1. City level only, or also barangay halls for a few barangays near UP BLISS?
2. Who verifies the other 16 LGUs' numbers, and how often are they re-checked?
3. Ask for precise location, or accept approximate and rely on the manual picker near borders?
4. Rollout: ship QC-only GPS (inside QC shows QC, elsewhere shows national hotlines plus a
   "your LGU isn't loaded yet" note) before all 17 lists are ready?

## Sources

- [faeldon/philippines-psgc-shapefiles]: geometry source, CC BY-IGO credit, PSGC matching.
- [faeldon/philippines-json-maps]: GeoJSON builds used for the tests above.
- [OCHA COD-AB Philippines](https://data.humdata.org/dataset/cod-ab-phl)
- [location permissions doc]: Android approximate vs precise accuracy, Android 17 location button.
- [Makati–Taguig boundary dispute](https://en.wikipedia.org/wiki/Makati%E2%80%93Taguig_boundary_dispute)
- [Daily Tribune, 2025-06-01: Taguig clinches final victory in Fort Bonifacio dispute](https://tribune.net.ph/2025/06/01/taguig-clinches-final-victory-in-fort-bonifacio-dispute)

[faeldon/philippines-psgc-shapefiles]: https://github.com/faeldon/philippines-psgc-shapefiles
[faeldon/philippines-json-maps]: https://github.com/faeldon/philippines-json-maps
[location permissions doc]: https://developer.android.com/develop/sensors-and-location/location/permissions
