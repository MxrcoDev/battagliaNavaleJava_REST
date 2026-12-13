package it.marcodev.models;

import java.time.LocalDateTime;

import it.marcodev.enums.GameResult;
import it.marcodev.enums.GameStatus;
import it.marcodev.game.GameManager;

public class Game {
    private final int id;
    private final Player p1;
    private Player p2;
    private GameStatus status;
    private final LocalDateTime timestamp;

    private GameManager manager;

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
        this.manager = new GameManager(this.p1.getUuid(), this.p2.getUuid());
        this.status = GameStatus.READY;

        return GameResult.SUCCESS;
    }

    public synchronized void startIfReady()
    {
        if (this.status == GameStatus.READY && this.manager.allShipsPlaced())
            this.status = GameStatus.IN_PROGRESS;
    }

    public synchronized void endGame()
    {
            this.status = GameStatus.FINISHED;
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

    public void setGameManager(GameManager manager){this.manager = manager;}
    public GameManager getGameManager(){return manager;}
}
