package it.marcodev.models;

import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.Set;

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

    private final Set<String> sawLastPolling = new HashSet<>();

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

    public synchronized void endGame(Player player)
    {

        if(player != null && player.getUuid() != null)
        {
            this.sawLastPolling.add(player.getUuid());
            player.setCurrentGame(0);
        }

        this.status = GameStatus.FINISHED;
    }

    // Segna che un player ha ricevuto FINISHED e ritorna true quando entrambi l'hanno visto
    public synchronized boolean bothPlayerFinished(String playerUuid)
    {
        if (playerUuid != null)
            this.sawLastPolling.add(playerUuid);

        int expectedPlayers = (this.p2 != null) ? 2 : 1;
        return this.status == GameStatus.FINISHED && this.sawLastPolling.size() >= expectedPlayers;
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

    public synchronized GameStatus getStatus() {
        return status;
    }

    public void setGameManager(GameManager manager){this.manager = manager;}
    public GameManager getGameManager(){return manager;}
}
