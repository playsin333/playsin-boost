// Values are always read from the machine. Null indicates no reliable reading.
internal sealed class TuneItem
{
    public string id {get;private set;}
    public string scope {get;private set;}
    public int? value {get;private set;}
    public string error {get;private set;}
    public string detail {get;private set;}
    internal TuneItem(string id,string scope,int? value,string error="",string detail="")
    {
        this.id=id;this.scope=scope??"";this.value=value;
        this.error=error??"";this.detail=detail??"";
    }
}
