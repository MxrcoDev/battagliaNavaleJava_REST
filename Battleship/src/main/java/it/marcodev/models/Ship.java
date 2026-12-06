package it.marcodev.models;

import it.marcodev.enums.GameHitStatus;
import it.marcodev.enums.GameOrientationShips;
import it.marcodev.enums.GameShips;

public class Ship
{

    private final GameShips type;
    private final GameOrientationShips orientation;

    Hit start;//Starting Cell of the Ship

    private boolean[] hitsShip;// length of the ship, if got shot change to true 

    public Ship(GameShips type, GameOrientationShips orientation, Hit start)
    {

        if(type == null)
            throw new IllegalArgumentException("Invalid type");

        if(orientation == null)
            throw new IllegalArgumentException("Invalid orientation");

        if(start == null)
            throw new IllegalArgumentException("Starting cell is invalid");

        this.type = type;
        this.orientation = orientation;

        this.start = new Hit(start.getX(), start.getY());

        hitsShip = new boolean[this.type.getLength()];

    }

    public GameShips getType(){return type;}
    
    public GameOrientationShips getOrientation(){return orientation;}

    public Hit getStart(){return new Hit(start.getX(), start.getY());}

    public int getLength(){return type.getLength();}

     // Coordinate della cella numero i (0 = cella di partenza)
    public int cellX(int i)
    {
        return orientation == GameOrientationShips.HORIZONTAL ? start.getX() + i : start.getX();
    }

    public int cellY(int i)
    {
        return orientation == GameOrientationShips.VERTICAL ? start.getY() + i : start.getY();
    }

    // La nave sta dentro una board quadrata di lato 10
    public boolean fitsIn()
    {
        int last = getLength() - 1;

        return start.getX() >= 0 && start.getY() >= 0
                && cellX(last) < 10 && cellY(last) < 10;
    }

    //controlla se la cella è occupata
    public boolean occupies(int px, int py)
    {
        return indexAt(px, py) != -1;
    }

    // Applica il colpo: imposta lo status sul Hit e lo restituisce (MISS, HIT o SUNK)
    public GameHitStatus receiveShot(Hit shot)
    {

        int i = indexAt(shot.getX(), shot.getY());
        GameHitStatus result;

        if (i == -1)
        {
            result = GameHitStatus.MISS;
        } else {
            hitsShip[i] = true;
            result = isSunk() ? GameHitStatus.SUNK : GameHitStatus.HIT;
        }

        shot.setStatus(result);
        return result;
    }

    public boolean isSunk()
    {
        for (boolean hit : hitsShip) {
            if (!hit) {
                return false;
            }
        }
        return true;
    }

    private int indexAt(int px, int py)
    {
        for (int i = 0; i < getLength(); i++)
            if (cellX(i) == px && cellY(i) == py)
                return i;
            
        return -1;
    }

}
