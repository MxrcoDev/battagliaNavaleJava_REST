package it.marcodev.models;

import java.util.Arrays;

import it.marcodev.enums.GameCellStatus;
import it.marcodev.enums.GameOrientationShips;
import it.marcodev.enums.GameShips;

public class Ship
{

    private final GameShips type;
    private final GameOrientationShips orientation;

    private Hit start;//Starting Cell of the Ship

    private GameCellStatus[] hitsShip;

    public Ship(GameShips type, GameOrientationShips orientation, Hit start)
    {

        //in questa fase è garantito il parsing grazie a BoardValidation
        //GameShips tempType = GameShips.valueOf(StrType);
        //GameOrientationShips tempOrientation = GameOrientationShips.valueOf(StrOrientation);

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

    //Coordinate della nave inserita
    //al posto di inserire tutta la nave simuliano la sua posizione in campo
    public int cellX(int i)
    {
        return orientation == GameOrientationShips.HORIZONTAL ? start.getX() + i : start.getX();
    }

    public int cellY(int i)
    {
        return orientation == GameOrientationShips.VERTICAL ? start.getY() + i : start.getY();
    }

    // La nave sta dentro una board quadrata di lato 10
    //TODO:vedere se lasciarla qua oppure metterla nei controlli di validazione
    //BoardValidation(ultima cosa da fare), controlla se ci sono le condizioni favorevoli
    //per iniziare una partita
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

    //Applica il colpo: imposta lo status sul Hit e lo restituisce (MISS, HIT o SUNK)

    //TODO qua usiamo la funzione se il colpo è nuovo,
    //il controllo per vedere se il player fa un colpo uguale a 1 dei
    //precedenti spetta a GameManager
    public GameCellStatus receiveShot(Hit shot)
    {

        int i = indexAt(shot.getX(), shot.getY());

        if (i == -1)
            return GameCellStatus.MISS;

        if(hitsShip[i] == GameCellStatus.INTACT)
        {
            hitsShip[i] = GameCellStatus.HIT;
            return GameCellStatus.HIT;
        }

        if(isSunk())
            Arrays.fill(hitsShip, GameCellStatus.SUNK);

        return hitsShip[i];
    }

    public boolean isSunk()
    {
        for (GameCellStatus status : hitsShip)
            if (status == GameCellStatus.INTACT)
                return false;

        return true;
    }

    //controlla in quale cella della nave cade il punto
    //se no cade da nessuna parte allora return -1
    private int indexAt(int px, int py)
    {
        for (int i = 0; i < getLength(); i++)
            if (cellX(i) == px && cellY(i) == py)
                    return i;
            
        return -1;
    }
}
