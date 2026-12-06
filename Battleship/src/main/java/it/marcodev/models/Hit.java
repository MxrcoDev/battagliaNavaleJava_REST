package it.marcodev.models;

import it.marcodev.enums.GameHitStatus;

public class Hit
{
    private int x;
    private int y;

    private GameHitStatus status;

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

    public GameHitStatus getStatus(){return status;}
    public void setStatus(GameHitStatus status){this.status = status;}
}
