package it.marcodev.dto.requestDTO;

public class CreateHitRequest
{
    //obbligatorio Integer, se il campo non è inserito l'attributo di default è 0
    private Integer x;
    private Integer y;

    public CreateHitRequest(){}

    public Integer getX(){return x;}
    public void setX(Integer x){this.x = x;}

    public Integer getY(){return y;}
    public void setY(Integer y){this.y = y;}
}
