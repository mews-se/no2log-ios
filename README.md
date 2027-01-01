# <img src="Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" alt="" width="40"> No2 Log

An iPhone app that logs toilet visits and shows what they add up to. One tap logs a visit. There is
no account, nothing to buy and no network traffic: the log stays on the phone.

It is on its way to the App Store. Support and the privacy policy are on
[no2log.martinstockzell.se](https://no2log.martinstockzell.se/).

- **Log**: the button, the last seven days, the current streak and the average per day. Undo right
  after a tap, or add a visit you forgot.
- **Timeline**: every visit by month, to edit or delete.
- **Statistics**: all time, or by week, month, year or a span you pick. Every visit on a 24 hour
  dial, when the first of the day usually comes and how much later on weekends, the week as a
  timetable, how long you go between visits, days by count, the trend and a few useless facts.
- **Settings**: hide the useless facts, and export and import the log as a text file.

## Building

Needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The Xcode project is generated
and not checked in:

```
xcodegen generate
open No2Log.xcodeproj
```

Debug builds take `-demo` as a launch argument, which opens the app on two made-up years kept in
memory. The app icon is drawn by `tools/icon.swift`; the command is in the file.

## The data

A visit is a time and the UTC offset where it was logged, so seven in the morning stays seven after
a trip. All statistics follow that clock. The backup file has one visit per line:

```
time
2026-06-23T07:31:05+02:00
```

## License

[MIT](LICENSE)
