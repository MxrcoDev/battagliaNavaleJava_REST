
# 📡 REST API Documentation

> Complete reference of the Battleship Server RESTful API.

![API](https://img.shields.io/badge/API-RESTful-171717?style=flat-square)
![Protocol](https://img.shields.io/badge/Protocol-HTTP-blue?style=flat-square)
![Format](https://img.shields.io/badge/Data_Format-JSON-green?style=flat-square)
![Version](https://img.shields.io/badge/Version-0.0-green?style=flat-square)

---

## 📑 Table of Contents

- [Overview](#-overview)
- [Base URL](#-base-url)
- [HTTP Status Codes](#-http-status-codes)
- [API Endpoints](#-api-endpoints)
  - [Games](#-games)
  - [Players](#-players)
  - [Game Board](#-game-board)
  - [Ship Placement](#-ship-placement)
  - [Attacks](#-attacks)
  - [Game Status](#-game-status)
- [Error Handling](#-error-handling)
- [Data Formats](#-data-formats)

---

## 🔎 Overview

The Battleship Server exposes a collection of RESTful endpoints that allow external applications to interact with the Battleship game.

The API handles game creation, player connections, ship placement, attack execution, and match progression.

The server manages the game logic and state, while clients are responsible for presenting the game interface and sending requests.

### Communication

- **Architecture:** REST
- **Protocol:** HTTP
- **Data format:** JSON
- **Content-Type:** `application/json`
- **HTTP methods:** GET, POST, PUT, DELETE

---

## 🌐 Base URL

All API requests must be sent to the server base URL.

```http
http://localhost:8080/BattleshipServer/api
```

The base URL may change depending on the deployment environment.

---

## 📊 HTTP Status Codes

The API uses standard HTTP status codes to indicate the result of each request.

| Status Code | Description |
|:---:|:---|
| `200 OK` | Request completed successfully |
| `201 Created` | Resource successfully created |
| `204 No Content` | Request completed without a response body |
| `400 Bad Request` | Invalid request or parameters |
| `401 Unauthorized` | Authentication required |
| `403 Forbidden` | Operation not permitted |
| `404 Not Found` | Requested resource not found |
| `409 Conflict` | Conflict with the current game state |
| `500 Internal Server Error` | Unexpected server error |

---

# 📡 API Endpoints

## 🎮 Games

Endpoints for creating, retrieving, and managing game sessions.

### Get All Games

Retrieve the list of available games.

**Request**

```http
GET /games
```

**Response — `200 OK`**

```json
{
  "games": [
    {
      "id": "game-001",
      "status": "WAITING",
      "players": 1,
      "maxPlayers": 2
    }
  ]
}
```

### Create Game

Create a new Battleship game session.

**Request**

```http
POST /games
```

**Response — `201 Created`**

```json
{
  "id": "game-001",
  "status": "WAITING",
  "players": 1,
  "maxPlayers": 2
}
```

### Get Game

Retrieve information about a specific game.

**Request**

```http
GET /games/{gameId}
```

**Path Parameters**

| Parameter | Type | Description |
|:---|:---|:---|
| `gameId` | String | Unique game identifier |

**Response — `200 OK`**

```json
{
  "id": "game-001",
  "status": "WAITING",
  "players": 1,
  "maxPlayers": 2
}
```

---

## 👥 Players

Endpoints for player connections and information.

### Join Game

Connect a player to an existing game session.

**Request**

```http
POST /games/{gameId}/join
```

**Response — `200 OK`**

```json
{
  "playerId": "player-002",
  "gameId": "game-001",
  "status": "JOINED"
}
```

### Get Player Information

Retrieve information about a player in a specific game.

**Request**

```http
GET /games/{gameId}/players/{playerId}
```

**Response — `200 OK`**

```json
{
  "id": "player-001",
  "status": "CONNECTED"
}
```

---

## 🗺️ Game Board

Endpoints for retrieving the player's game board.

### Get Player Board

Retrieve the board associated with a specific player.

**Request**

```http
GET /games/{gameId}/players/{playerId}/board
```

**Response — `200 OK`**

```json
{
  "size": 10,
  "cells": [
    {
      "x": 0,
      "y": 0,
      "state": "UNKNOWN"
    },
    {
      "x": 1,
      "y": 0,
      "state": "UNKNOWN"
    }
  ]
}
```

---

## 🚢 Ship Placement

Endpoints for positioning ships on the player's board.

### Place Ships

Submit the ship positions for a player.

**Request**

```http
POST /games/{gameId}/players/{playerId}/ships
```

**Request Body**

```json
{
  "ships": [
    {
      "type": "CARRIER",
      "x": 0,
      "y": 0,
      "orientation": "HORIZONTAL"
    },
    {
      "type": "BATTLESHIP",
      "x": 2,
      "y": 2,
      "orientation": "VERTICAL"
    }
  ]
}
```

**Response — `200 OK`**

```json
{
  "status": "PLACED",
  "message": "Ships successfully placed."
}
```

---

## 🎯 Attacks

Endpoints for executing attacks against the opponent's board.

### Execute Attack

Launch an attack at the specified coordinates.

**Request**

```http
POST /games/{gameId}/shots
```

**Request Body**

```json
{
  "playerId": "player-001",
  "x": 4,
  "y": 6
}
```

**Response — `200 OK`**

```json
{
  "result": "HIT",
  "x": 4,
  "y": 6,
  "gameStatus": "IN_PROGRESS"
}
```

Possible attack results:

| Result | Description |
|:---|:---|
| `HIT` | An opponent's ship was hit |
| `MISS` | The attack missed |
| `SUNK` | An opponent's ship was destroyed |

---

## 📈 Game Status

Endpoints for retrieving the current state of a match.

### Get Game Status

Retrieve the current status of a game.

**Request**

```http
GET /games/{gameId}/status
```

**Response — `200 OK`**

```json
{
  "gameId": "game-001",
  "status": "IN_PROGRESS",
  "currentTurn": "player-001",
  "winner": null
}
```

Possible game states:

| Status | Description |
|:---|:---|
| `WAITING` | Waiting for another player |
| `SETUP` | Players are positioning their ships |
| `IN_PROGRESS` | The match is ongoing |
| `FINISHED` | The match has ended |

---

## ⚠️ Error Handling

When a request cannot be processed, the server returns an appropriate HTTP status code and a JSON response describing the error.

**Example — `400 Bad Request`**

```json
{
  "error": "INVALID_COORDINATES",
  "message": "The specified coordinates are outside the board."
}
```

**Example — `404 Not Found`**

```json
{
  "error": "GAME_NOT_FOUND",
  "message": "The requested game does not exist."
}
```

---

## 📦 Data Formats

### Coordinates

Board coordinates are represented using two integer values:

| Field | Description |
|:---|:---|
| `x` | Horizontal coordinate |
| `y` | Vertical coordinate |

Coordinates start at `0` and end at `9` on a standard 10x10 board.

### Orientation

Ships can be positioned using the following orientations:

- `HORIZONTAL`
- `VERTICAL`

---

## 📚 Related Documentation

| Document | Description |
|:---|:---|
| [Installation](./INSTALLATION.md) | Setup and deployment instructions |
| [Architecture](./ARCHITECTURE.md) | Project architecture |
| [Environment Configuration](./ENVCONFIG.md) | Environment configuration |
| [Game Rules](./RULES.md) | Battleship game rules |
| [Examples](./EXAMPLES.md) | API usage examples |

---

## 🧭 Navigation

<p align="center">
  <a href="../README.md">
    <img src="https://img.shields.io/badge/⌂_Home-171717?style=for-the-badge" alt="Home"/>
  </a>
  <a href="../README.md">
    <img src="https://img.shields.io/badge/←_Previous_Page-444444?style=for-the-badge" alt="Previous Page"/>
  </a>
  <a href="./INSTALLATION.md">
    <img src="https://img.shields.io/badge/Next_Page_→-444444?style=for-the-badge" alt="Next Page"/>
  </a>
</p>

---

<p align="center">
  <sub>Battleship Server · API Documentation · Marco Gavioli & Teo Vannella</sub>
</p>
