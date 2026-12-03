package it.marcodev.dto;

import it.marcodev.models.Player;

public class CreateGameRequest {
    private Player p1;

    public CreateGameRequest() {}

    public Player getP1() {
        return p1;
    }

    public void setP1(Player p1) {
        this.p1 = p1;
    }
}
