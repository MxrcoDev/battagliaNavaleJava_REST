package it.marcodev.models;

import java.util.Arrays;

import it.marcodev.enums.GameCellStatus;
import it.marcodev.enums.shipEnums.GameOrientationShips;
import it.marcodev.enums.shipEnums.GameShips;

public class Ship
{

    private final GameShips type;
    private final GameOrientationShips orientation;

    private final Hit start;//Starting Cell of the Ship

    private final GameCellStatus[] hitsShip;

    private int counter = 0;//celle colpite, lo aggiorna solo receiveShot

    public Ship(GameShips type, GameOrientationShips orientation, Hit start)
    {

        if(type == null)
            throw new IllegalArgumentException("Missing type");

        if(orientation == null)
            throw new IllegalArgumentException("Missing orientation");

        if(start == null)
            throw new IllegalArgumentException("Starting cell is missing");

        this.type = type;
        this.orientation = orientation;

        this.start = new Hit(start.getX(), start.getY());

        hitsShip = new GameCellStatus[this.type.getLength()];
        Arrays.fill(hitsShip, GameCellStatus.INTACT);

    }

    public GameShips getType(){return type;}

    public GameOrientationShips getOrientation(){return orientation;}

    public Hit getStart(){return new Hit(start.getX(), start.getY());}

    public int getLength(){return type.getLength();}

    //copia dello stato delle celle, per costruire la risposta
    public GameCellStatus[] getCellStatuses(){return hitsShip.clone();}

    //Coordinate della cella numero i (0 = cella di partenza)
    //al posto di inserire tutta la nave simuliano la sua posizione in campo
    public int cellX(int i)
    {
        return orientation == GameOrientationShips.HORIZONTAL ? start.getX() + i : start.getX();
    }

    public int cellY(int i)
    {
        return orientation == GameOrientationShips.VERTICAL ? start.getY() + i : start.getY();
    }

    public boolean isSunk(){return counter == hitsShip.length;}

    //Applica il colpo e restituisce MISS, HIT o SUNK
    //il controllo del colpo gia' sparato spetta a GameManager
    public GameCellStatus receiveShot(Hit shot)
    {

        int i = indexAt(shot.getX(), shot.getY());

        if (i == -1)
            return GameCellStatus.MISS;

        if(hitsShip[i] == GameCellStatus.INTACT)
        {
            hitsShip[i] = GameCellStatus.HIT;
            counter++;
        }

        if(counter == hitsShip.length)
            Arrays.fill(hitsShip, GameCellStatus.SUNK);

        return hitsShip[i];
    }

    //controlla in quale cella della nave cade il punto
    //se non cade da nessuna parte allora return -1
    private int indexAt(int px, int py)
    {
        for (int i = 0; i < getLength(); i++)
            if (cellX(i) == px && cellY(i) == py)
                return i;

        return -1;
    }
}