package it.marcodev.models;

public class Board
{
    private Ship[] shipsPlayer;

    public Board(Ship[] shipsPlayer)
    {
        this.shipsPlayer = shipsPlayer;
    }

    public Ship[] getShipsPlayer(){return shipsPlayer.clone();}
    public int getLength(){return shipsPlayer.length;}
}
