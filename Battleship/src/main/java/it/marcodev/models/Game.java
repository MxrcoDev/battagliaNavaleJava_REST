package it.marcodev.models;

import it.marcodev.enums.GameStatus;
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

    public synchronized void join(Player p2) {

        if (p2 == null) {
            throw new IllegalArgumentException("Invalid player");
        }

        if (p1.getUuid().equals(p2.getUuid())) {
            throw new IllegalArgumentException("Player already in game");
        }

        if (this.p2 != null || this.status != GameStatus.WAITING) {
            throw new IllegalStateException("Game " + id + " is not available");
        }

        this.p2 = p2;
        this.status = GameStatus.READY;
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
