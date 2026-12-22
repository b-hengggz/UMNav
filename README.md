# 🚌 Bum: The UM Campus Bus Planner

**Get anywhere on Universiti Malaya's campus by bus and on foot, without asking the group chat.**

[⬇️ Download the APK (v1.1.0)](https://github.com/b-hengggz/UMNav/releases/download/v1.1.0/UMNav-v1.1.0.apk) · [Release notes](https://github.com/b-hengggz/UMNav/releases/tag/v1.0.0)

---

## 😩 The problem

UM has six shuttle routes (AB, BA, C, D, E, 13), plus RapidKL feeders (T815 all day, T789 at weekends and lunchtime). Getting around is still guesswork:

- **Nobody knows which bus to take.** The routes exist as a PDF timetable and word of mouth. New students, and plenty of seniors, end up asking in group chats or just walking.
- **The loop catches people out.** Every run ends at UM Central. You can't stay on from KK1 back up to KK10. You have to get off and wait for the next run, and most students only learn this the hard way.
- **Evenings are worse.** After 6 PM the buses go hourly, and some routes skip the 6 PM run. Miss one and you could wait almost an hour.
- **Walking is a gamble.** Campus is hilly, with fences, the highway and dead-end paths. A short distance on the map can be a long walk.

## 💡 Our solution

Bum is a trip planner built only for UM. Pick where you are and where you're going, and it gives you the fastest real way there, combining walking and buses.

- **Door-to-door trips:** walk to the stop, which bus to take, where to get off, and the walk to your destination.
- **Built on the real rules:** it follows the UM Central loop rule and the official evening timetable. If walking is faster than waiting, it tells you.
- **Real walking paths:** walks follow actual campus footpaths from OpenStreetMap, including indoor corridors, never straight lines. That covers over 1,000 stop walks and over 12,000 walking-only trips.
- **Animated journey map:** replays your trip step by step, in the order you travel it.

## ✨ Features

| | |
|---|---|
| 🗺️ **Plan a trip** | Any campus place to any campus place: colleges (KK1 to KK12), faculties, DTC, UM Central, MRT |
| ⏰ **Leave now or arrive by** | Plan around when you need to be there, like an 8 AM class |
| 🔀 **Alternatives** | The fastest option plus up to four others |
| 🎬 **Journey map** | Animated route with numbered stops and a replay button |
| 🚏 **Bus routes tab** | Every route, its stops, and its schedule, searchable |
| ⭐ **Saved and recent trips** | Your daily commute is one tap away |
| 🎨 **UM identity** | Official UM colours, with a Dewan Tunku Canselor backdrop |

## 📱 How to use it

1. **Install:** download the APK above on an Android phone and allow installs from your browser when asked.
2. **Unlock:** swipe the bus across the slider on the lock screen.
3. **Plan:** on the Plan tab, set **From** and **To**. Start typing a place, such as "KK8" or "FSKTM", and pick from the suggestions.
4. **Pick a time:** leave now, or tap the time chip to choose a time or set **Arrive by**.
5. **Read your trip:** each card shows the total time, and each walk and bus leg in order.
6. **See it on the map:** tap **Show on map** to watch the journey animate, and **Replay** to see it again.
7. **Save it:** tap the ☆ to keep trips you take often. They appear in Settings.
8. **Browse routes:** open the **Bus routes** tab to see every route's stops and timetable.

## 🎯 Who it's for

Built for UM students living in the residential colleges, starting with [friend's name], [faculty], who uses Bum to plan the trip from KK8 to class. *(Add the proof screenshot or quote here.)*

## 🛠️ How it's built

- **Flutter** (Android, plus iOS and web builds)
- **Custom route planner** that models UM's loop-based shuttles, the timed schedules and walking transfers
- **Walking network** worked out from OpenStreetMap campus footpaths, computed ahead of time so the app works offline
- **58 automated tests** covering the planner, schedules and walking paths
- **CI with GitHub Actions:** every release is tested, built and published automatically

## 🚀 What's next

- Live bus locations
- Alerts for the last bus of the night
- Bahasa Melayu language option
- Play Store release

## 👥 Team SON

Lim Bi Heng - Full Stack lead, Team Coordination
Wai Zheng Hao - Frontend lead
Aaron Ng Qiao Ze - UI Designer, Visual Designer
Haireshwaran - Lead Pitcher, QA tester

---

*Made at UM, for UM. ILMUcode: Jom Bina 2026.*
