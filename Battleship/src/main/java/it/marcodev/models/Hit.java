package it.marcodev.models;

import it.marcodev.enums.GameCellStatus;

public class Hit
{
    private int x;
    private int y;

    //non da problemi durante il controllo del risultato del colpo,
    //il colpo viene processato e ritorna 1 di questi 3 stati: HIT, MISS o SUNK
    private GameCellStatus status = GameCellStatus.INTACT;

    public Hit(){}

    public Hit(int x, int y)
    {
        this.x = x;
        this.y = y;
    }

    public int getX(){return x;}
    public void setX(int x){this.x = x;}

    public int getY(){return y;}
    public void setY(int y){this.y = y;}

    public GameCellStatus getStatus(){return status;}
    public void setStatus(GameCellStatus status){this.status = status;}
}
