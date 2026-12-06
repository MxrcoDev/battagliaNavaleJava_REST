package it.marcodev.models;

import it.marcodev.enums.GameStatus;
import it.marcodev.enums.GameResult;

import java.time.LocalDateTime;

public class Game {
    private final int id;
    private final Player p1;
    private Player p2;
    private GameStatus status;
    private final LocalDateTime timestamp;

    public Game(int id, Player p1) {
        this.id = id;
        this.p1 = p1;
        this.status = GameStatus.WAITING;
        this.timestamp = LocalDateTime.now();
    }

    public synchronized GameResult join(Player p2) {

        if (p2 == null) {
            return GameResult.INVALID_PLAYER;
        }

        if (p1.getUuid().equals(p2.getUuid())) {
            return GameResult.INVALID_PLAYER;
        }

        if (p2.getCurrentGameId() != 0) {
            return GameResult.PLAYER_ALREADY_IN_GAME;
        }

        if (this.p2 != null || this.status != GameStatus.WAITING) {
            return GameResult.GAME_FULL;
        }

        this.p2 = p2;
        p2.setCurrentGame(getId());
        this.status = GameStatus.READY;

        return GameResult.SUCCESS;
    }

    public int getId() {
        return id;
    }

    public Player getP1() {
        return p1;
    }

    public Player getP2() {
        return p2;
    }

    public LocalDateTime getTimestamp() {
        return timestamp;
    }

    public GameStatus getStatus() {
        return status;
    }
}
