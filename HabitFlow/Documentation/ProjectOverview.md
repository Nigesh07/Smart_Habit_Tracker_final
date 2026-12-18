# HabitFlow – Project Overview

## Introduction

**HabitFlow** (Smart Habit & Daily Routine Tracker) is a native iPhone productivity and health application built with **Swift**, **SwiftUI**, **MVVM**, and **Firebase** (Firebase Authentication and Cloud Firestore). It empowers multiple individual users to build positive daily routines, track completion status, preserve historical streaks, receive tailored local reminders, and visualize consistency over time.

## Problem Statement

Maintaining consistent daily habits is difficult when users lack structured visibility into their schedules, historical streaks, and daily completion progress. Generic note apps or simple checklists do not distinguish between scheduled and unscheduled days, fail to preserve past schedule configurations when routines evolve, and often lack strict multi-user privacy isolation.

## Proposed Solution

HabitFlow provides:
- **Individual User Accounts**: Authenticated via Firebase Authentication (`Email/Password`), with strict per-user Firestore isolation (`users/{uid}/...`).
- **Biometric Protection**: Optional Face ID / Touch ID locking via `LocalAuthentication`, securely bound to the authenticated Firebase UID in the iOS Keychain.
- **Schedule-Aware Tracking**: Supports Daily, Weekdays, Weekends, and Custom weekday schedules, recording schedule-history snapshots and archive/restore lifecycle events so historical streak calculations remain accurate.
- **Deterministic Daily Logs**: Stores one Firestore document per habit per calendar day (`logs/{yyyy-MM-dd}`), preventing duplicate logs.
- **Native Analytics & Charts**: Built with **Swift Charts** for weekly, monthly, and category-level insights.
- **Local Reminders**: UserNotifications scheduled per habit and reconciled automatically on changes or logout.

## Platform & Target Specifications

| Specification | Value |
| :--- | :--- |
| Platform | Apple iPhone (iOS) |
| Minimum Deployment Target | iOS 17.0 |
| Orientation | Portrait only |
| Language / UI | Swift / SwiftUI |
| Architecture | Strict MVVM with Repository & Service Layers |
| Backend | Firebase Authentication & Cloud Firestore |
| Dependency Manager | Swift Package Manager |
