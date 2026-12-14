/*

    come esempio è stato seguito il JSON da ottenere per inserire le navi come scritto nel README.md

    Parte:
    POST /games/{gameId}/ships

*/

package it.marcodev.dto.requestDTO;

public class CreateShipRequest
{
    
    private String type;
    private String orientation;

    //obbligatorio Integer, se il campo non è inserito l'attributo di default è 0
    private Integer x;
    private Integer y;

    public CreateShipRequest(){}

    public String getType(){return type;}
    public void setType(String type){this.type = type;}

    public String getOrientation(){return orientation;}
    public void setOrientation(String orientation){this.orientation = orientation;}

    public Integer getX(){return x;}
    public void setX(Integer x){this.x = x;}

    public Integer getY(){return y;}
    public void setY(Integer y){this.y = y;}

}
