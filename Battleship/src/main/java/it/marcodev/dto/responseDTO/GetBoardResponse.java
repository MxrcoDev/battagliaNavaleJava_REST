package it.marcodev.dto.responseDTO;

import java.util.ArrayList;
import java.util.Map;

import it.marcodev.enums.GameCellStatus;
import it.marcodev.models.Hit;

public class GetBoardResponse
{
    private Map<String, GameCellStatus[]> myShips;
    private ArrayList<Hit> myShots;

    public GetBoardResponse(){}

    public Map<String, GameCellStatus[]> getMyShips(){return myShips;}
    public void setMyShips(Map<String, GameCellStatus[]> myShips){this.myShips = myShips;}

    public ArrayList<Hit> getMyShots(){return myShots;}
    public void setMyShots(ArrayList<Hit> myShots){this.myShots = myShots;}

}