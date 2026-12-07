# ClearCue – Technical Integration Guide

## System Overview

ClearCue combines an Apple Watch application developed using SwiftUI with calendar event processing functionality.

## Main Components

### Apple Watch Application

The Apple Watch application is responsible for displaying simplified instructions, managing user preferences and providing notification and voice assistance.

### Apple Calendar

Calendar events provide information that can be processed and presented as simplified instructions.

### Calendar API

The Python API processes calendar event information into smaller pieces of text suitable for display on an Apple Watch.

### Local Parser

The application also includes local event parsing functionality.

## Important Source Files

| File | Responsibility |
|---|---|
| ClearCueApp.swift | Application entry point |
| ContentView.swift | Main interface |
| AppState.swift | Shared application state |
| APIService.swift | Remote API communication |
| LocalParser.swift | Local event processing |
| Models.swift | Application data structures |
| NotificationDelegate.swift | Notification handling |
| SettingsView.swift | User preferences |

## API Endpoint

https://apple-calendar-event-parser.onrender.com/parse-event

## Technologies

- Swift
- SwiftUI
- watchOS
- EventKit
- UserNotifications
- AVFoundation
- Python
- REST API

## Repository Locations

The Apple Watch source code is located in Apple-Watch-App/Final-App/.

The Python API source code is located in Calendar-API/.

## Privacy

Personal calendar information and credentials should not be included in the GitHub repository.
