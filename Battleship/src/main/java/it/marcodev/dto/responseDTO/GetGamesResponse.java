package it.marcodev.dto.responseDTO;

import java.time.LocalDateTime;

import it.marcodev.enums.GameStatus;
import it.marcodev.models.Player;

public class GetGamesResponse {
    private int id;
    private GameStatus status;
    private LocalDateTime timestamp;
    private String[] players = new String[2];


    public GetGamesResponse() {}

    public int getId() { return id; }
    public void setId(int id) { this.id = id; }
    public GameStatus getStatus() { return status; }
    public void setStatus(GameStatus status) { this.status = status; }
    public LocalDateTime getTimestamp() { return timestamp; }
    public void setTimestamp(LocalDateTime timestamp) { this.timestamp = timestamp; }
    public String[] getPlayers() {return players; }
    public void setPlayers(Player p1, Player p2) {
        players[0] = p1 != null ? p1.getUsername() : null;
        players[1] = p2 != null ? p2.getUsername() : null;
    }
}
