package it.marcodev.dto.responseDTO;

import it.marcodev.models.Hit;

public class CreateLastActionResponse
{
    String playerId;
    Hit lastHit;

    public CreateLastActionResponse(){}

    public String getPlayerId(){return playerId;}
    public void setPlayerId(String playerId){this.playerId = playerId;}

    public Hit getLastHit(){return lastHit;}
    public void setLastHit(Hit lastHit){this.lastHit = lastHit;}
}
