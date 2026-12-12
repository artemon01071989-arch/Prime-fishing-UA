using UnityEngine;
using UnityEngine.UI;
using UnityEngine.EventSystems;
using System.Collections;

public class GameBootstrap : MonoBehaviour
{
    public static GameBootstrap Instance;
    Text status;
    Text fishCountText;
    Text levelText;
    Text locationText;
    int fishCount;
    int experience;
    int playerLevel = 1;
    int locationIndex;
    bool waitingForBite;
    bool biteReady;
    float biteTimer;
    Transform rodTip;
    LineRenderer fishingLine;
    Camera playerCamera;
    CharacterController controller;
    float yaw, pitch;
    Vector2 lookTouch;
    bool looking;
    float moveX, moveY;
    bool castRequested, hookRequested;
    GameObject bobber;
    GameObject riverWater;
    Material waterMaterial;
    Material grassMaterial;
    Material foliageMaterial;
    GameObject lastCatch;
    Transform fishTail;
    float fishTailTime;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Boot()
    {
        if (FindObjectOfType<GameBootstrap>() == null)
            new GameObject("GameBootstrap").AddComponent<GameBootstrap>();
    }

    void Awake()
    {
        if (Instance != null && Instance != this) { Destroy(gameObject); return; }
        Instance = this;
        Application.targetFrameRate = 60;
        BuildWorld();
        BuildPlayer();
        BuildUI();
        ApplyLocationProfile();
    }

    void Update()
    {
        HandleInput();
        if (waitingForBite)
        {
            biteTimer -= Time.deltaTime;
            if (biteTimer <= 0f)
            {
                waitingForBite = false;
                biteReady = true;
                SetStatus("КЛЮЄ! Натисни ПІДСІКАННЯ!");
                if (bobber) bobber.transform.position += Vector3.down * 0.22f;
            }
        }
        if (fishTail) { fishTailTime += Time.deltaTime * 8f; fishTail.localRotation = Quaternion.Euler(0, Mathf.Sin(fishTailTime) * 28f, 0); }
        if (fishingLine && bobber && playerCamera)
        {
            fishingLine.SetPosition(0, rodTip.position);
            fishingLine.SetPosition(1, bobber.transform.position);
        }
    }

    void BuildWorld()
    {
        RenderSettings.ambientLight = new Color(0.58f, 0.63f, 0.68f);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(0.66f, 0.73f, 0.76f);
        RenderSettings.fogDensity = 0.006f;
        var sun = new GameObject("Sun").AddComponent<Light>();
        sun.type = LightType.Directional; sun.intensity = 1.15f;
        sun.transform.rotation = Quaternion.Euler(48, -32, 0);
        Material grass = Mat(new Color(0.20f,0.31f,0.16f));
        grassMaterial = grass;
        Material sand = Mat(new Color(0.43f,0.37f,0.25f));
        Material water = Mat(new Color(0.07f,0.29f,0.36f,0.88f));
        waterMaterial = water;
        foliageMaterial = leaves;
        Material bark = Mat(new Color(0.20f,0.13f,0.08f));
        Material leaves = Mat(new Color(0.12f,0.25f,0.12f));
        Cube("Лівий берег", new Vector3(-8,-0.5f,0), new Vector3(12,1,80), grass);
        Cube("Правий берег", new Vector3(8,-0.5f,0), new Vector3(12,1,80), grass);
        Cube("Піщана коса", new Vector3(-2.3f,-0.05f,5), new Vector3(3.2f,0.25f,15), sand);
        riverWater = Cube("Річка Горинь", new Vector3(0,-0.12f,0), new Vector3(4.2f,0.18f,100), water);
        for (int i=0;i<26;i++)
        {
            float z = -35 + i*2.8f;
            Tree(new Vector3(-5.2f + Mathf.Sin(i*2.1f)*1.3f,0,z), bark, leaves);
            Tree(new Vector3(5.3f + Mathf.Cos(i*1.7f)*1.2f,0,z+1.1f), bark, leaves);
        }
        for (int i=0;i<34;i++)
        {
            float z=-25+i*1.55f;
            CreateReed(new Vector3(-1.95f,0,z));
            CreateReed(new Vector3(1.95f,0,z+0.4f));
        }
        Cube("Далекий ліс", new Vector3(0,1,48), new Vector3(45,5,2), leaves);
    }

    void BuildPlayer()
    {
        var p = new GameObject("Гравець");
        controller = p.AddComponent<CharacterController>();
        controller.height=1.75f; controller.radius=0.28f; controller.center=new Vector3(0,0.88f,0);
        p.transform.position=new Vector3(-3.7f,0,0);
        var camObj = new GameObject("Камера від першої особи");
        camObj.transform.SetParent(p.transform);
        camObj.transform.localPosition=new Vector3(0,1.55f,0);
        playerCamera=camObj.AddComponent<Camera>();
        playerCamera.fieldOfView=72;
        camObj.AddComponent<AudioListener>();
        BuildRod(camObj.transform);
    }

    void BuildRod(Transform parent)
    {
        var rod=GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        rod.name="Вудилище";
        rod.transform.SetParent(parent);
        rod.transform.localPosition=new Vector3(0.42f,-0.34f,0.72f);
        rod.transform.localRotation=Quaternion.Euler(12,0,-58);
        rod.transform.localScale=new Vector3(0.025f,0.72f,0.025f);
        rod.GetComponent<Renderer>().material=Mat(new Color(0.10f,0.11f,0.12f));
        rodTip=new GameObject("Кінчик вудки").transform;
        rodTip.SetParent(parent); rodTip.localPosition=new Vector3(0.82f,0.30f,1.35f);
        fishingLine=new GameObject("Волосінь").AddComponent<LineRenderer>();
        fishingLine.positionCount=2; fishingLine.startWidth=0.008f; fishingLine.endWidth=0.004f;
        fishingLine.material=Mat(Color.white);
        fishingLine.enabled=false;
    }

    void BuildUI()
    {
        var canvasObj=new GameObject("Інтерфейс",typeof(Canvas),typeof(CanvasScaler),typeof(GraphicRaycaster));
        var canvas=canvasObj.GetComponent<Canvas>(); canvas.renderMode=RenderMode.ScreenSpaceOverlay;
        new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));
        var scaler=canvasObj.GetComponent<CanvasScaler>(); scaler.uiScaleMode=CanvasScaler.ScaleMode.ScaleWithScreenSize;
        scaler.referenceResolution=new Vector2(1080,1920);
        Panel(canvas.transform,new Vector2(0.5f,1),new Vector2(0.5f,1),new Vector2(0,0),new Vector2(980,170),new Color(0.02f,0.06f,0.07f,0.78f));
        Label(canvas.transform,"ПРИГОДИ ДІДА ПЕТРА",30,new Vector2(0.5f,0.96f),new Vector2(900,65),Color.white);
        locationText=Label(canvas.transform,"ЛОКАЦІЯ: ГОРИНЬ",22,new Vector2(0.22f,0.88f),new Vector2(390,48),Color.white);
        levelText=Label(canvas.transform,"РІВЕНЬ 1  •  ДОСВІД 0",22,new Vector2(0.77f,0.88f),new Vector2(390,48),new Color(1f,0.83f,0.35f));
        status=Label(canvas.transform,"Закинь вудку у воду",25,new Vector2(0.5f,0.81f),new Vector2(900,60),new Color(1f,0.83f,0.35f));
        fishCountText=Label(canvas.transform,"РИБА: 0",24,new Vector2(0.87f,0.74f),new Vector2(230,55),Color.white);
        ButtonUI(canvas.transform,"ЗАКИНУТИ",new Vector2(0.82f,0.17f),new Vector2(280,105),()=>castRequested=true);
        ButtonUI(canvas.transform,"ПІДСІКАННЯ",new Vector2(0.82f,0.29f),new Vector2(280,105),()=>hookRequested=true);
        ButtonUI(canvas.transform,"ЗМІНИТИ ЛОКАЦІЮ",new Vector2(0.18f,0.17f),new Vector2(300,92),NextLocation);
        Label(canvas.transform,"ЛІВИЙ ПАЛЕЦЬ — РУХ  •  ПРАВИЙ — ОГЛЯД",19,new Vector2(0.5f,0.035f),new Vector2(900,45),Color.white);
    }

    void HandleInput()
    {
#if UNITY_EDITOR || UNITY_STANDALONE
        moveX=Input.GetAxis("Horizontal"); moveY=Input.GetAxis("Vertical");
        if (Input.GetMouseButtonDown(0)) { looking=true; lookTouch=Input.mousePosition; }
        if (Input.GetMouseButtonUp(0)) looking=false;
        if (looking && Input.GetMouseButton(0))
        {
            Vector2 now=Input.mousePosition; Vector2 d=now-lookTouch; lookTouch=now;
            yaw+=d.x*0.12f; pitch-=d.y*0.12f;
        }
#endif
        if (Input.touchCount>0)
        {
            moveX=0; moveY=0;
            foreach (Touch t in Input.touches)
            {
                if (t.position.x<Screen.width*0.42f)
                {
                    Vector2 v=(t.position-new Vector2(Screen.width*0.20f,Screen.height*0.22f))/140f;
                    moveX=Mathf.Clamp(v.x,-1,1); moveY=Mathf.Clamp(v.y,-1,1);
                }
                else if (t.phase==TouchPhase.Moved)
                { yaw+=t.deltaPosition.x*0.12f; pitch-=t.deltaPosition.y*0.12f; }
            }
        }
        pitch=Mathf.Clamp(pitch,-70,70);
        controller.transform.rotation=Quaternion.Euler(0,yaw,0);
        playerCamera.transform.localRotation=Quaternion.Euler(pitch,0,0);
        Vector3 move=controller.transform.forward*moveY+controller.transform.right*moveX;
        controller.Move(move*2.4f*Time.deltaTime+Vector3.down*9.81f*Time.deltaTime);
        if (castRequested) { castRequested=false; Cast(); }
        if (hookRequested) { hookRequested=false; Hook(); }
    }

    void Cast()
    {
        if (waitingForBite || biteReady) { SetStatus("Спочатку витягни снасть!"); return; }
        Vector3 pos=playerCamera.transform.position+playerCamera.transform.forward*5f+Vector3.down*1.3f;
        pos.x=Mathf.Clamp(pos.x,-1.8f,1.8f);
        if (bobber) Destroy(bobber);
        bobber=GameObject.CreatePrimitive(PrimitiveType.Sphere);
        bobber.name="Поплавок"; bobber.transform.position=pos; bobber.transform.localScale=Vector3.one*0.16f;
        bobber.GetComponent<Renderer>().material=Mat(new Color(1f,0.32f,0.08f));
        fishingLine.enabled=true;
        waitingForBite=true; biteTimer=Random.Range(5f,13f);
        SetStatus("Поплавок на воді. Чекаємо на клювання...");
    }

    void Hook()
    {
        if (!biteReady) { SetStatus("Ще не клює. Терпіння, рибалко!"); return; }
        biteReady=false; fishCount++; fishCountText.text="РИБА: "+fishCount;
        if (bobber) bobber.transform.position=playerCamera.transform.position+playerCamera.transform.forward*1.2f;
        fishingLine.enabled=false;
        string[] species = { "Щука", "Окунь", "Карась", "Плітка" };
        float[] minWeight = { 0.8f, 0.15f, 0.2f, 0.1f };
        float[] maxWeight = { 5.5f, 1.2f, 1.8f, 0.7f };
        int kind = Random.Range(0, species.Length);
        float weight = Random.Range(minWeight[kind], maxWeight[kind]);
        CreateCaughtFish(kind);
        AddExperience(10 + Mathf.RoundToInt(weight * 2f));
        SetStatus("УЛОВ: " + species[kind] + " • " + weight.ToString("0.00") + " кг");
    }



    void AddExperience(int amount)
    {
        experience += amount;
        int newLevel = experience < 30 ? 1 : experience < 70 ? 2 : experience < 120 ? 3 : 4;
        if (newLevel > playerLevel)
        {
            playerLevel = newLevel;
            SetStatus("НОВИЙ РІВЕНЬ! Тепер доступні нові водойми.");
        }
        if (levelText) levelText.text = "РІВЕНЬ " + playerLevel + "  •  ДОСВІД " + experience;
    }

    void NextLocation()
    {
        string[] names = { "ГОРИНЬ", "ДНІПРО", "СВІТЯЗЬ", "НОБЕЛЬ" };
        int[] requiredLevels = { 1, 2, 3, 4 };
        int next = (locationIndex + 1) % names.Length;
        if (playerLevel < requiredLevels[next])
        {
            SetStatus("ЛОКАЦІЯ " + names[next] + " ВІДКРИЄТЬСЯ НА " + requiredLevels[next] + " РІВНІ.");
            return;
        }
        locationIndex = next;
        ApplyLocationProfile();
        if (locationText) locationText.text = "ЛОКАЦІЯ: " + names[locationIndex];
        SetStatus("Ви прибули: " + names[locationIndex] + ". Змінено вигляд водойми та берега.");
    }


    void ApplyLocationProfile()
    {
        // Художні профілі прототипу, не точна GIS-географія.
        string[] names = { "ГОРИНЬ", "ДНІПРО", "СВІТЯЗЬ", "НОБЕЛЬ" };
        Color[] waters = { new Color(0.07f,0.29f,0.36f), new Color(0.10f,0.34f,0.48f), new Color(0.13f,0.48f,0.57f), new Color(0.08f,0.25f,0.31f) };
        Color[] banks = { new Color(0.20f,0.31f,0.16f), new Color(0.28f,0.30f,0.17f), new Color(0.24f,0.39f,0.22f), new Color(0.16f,0.29f,0.17f) };
        Color[] fogs = { new Color(0.66f,0.73f,0.76f), new Color(0.72f,0.76f,0.78f), new Color(0.68f,0.79f,0.80f), new Color(0.60f,0.69f,0.68f) };
        float[] widths = { 4.2f, 8.5f, 6.2f, 5.4f };
        if (riverWater) { riverWater.name = "Водойма — " + names[locationIndex]; riverWater.transform.localScale = new Vector3(widths[locationIndex],0.18f,100f); }
        if (waterMaterial) waterMaterial.color = waters[locationIndex];
        if (grassMaterial) grassMaterial.color = banks[locationIndex];
        if (foliageMaterial) foliageMaterial.color = Color.Lerp(banks[locationIndex], new Color(0.08f,0.18f,0.10f), 0.35f);
        RenderSettings.fogColor = fogs[locationIndex];
        RenderSettings.ambientLight = Color.Lerp(Color.white, fogs[locationIndex], 0.28f);
        if (locationText) locationText.text = "ЛОКАЦІЯ: " + names[locationIndex];
        if (bobber) { Destroy(bobber); bobber = null; }
        if (lastCatch) { Destroy(lastCatch); lastCatch = null; }
        fishTail = null;
        if (fishingLine) fishingLine.enabled = false;
        waitingForBite = false;
        biteReady = false;
    }

    void CreateCaughtFish(int kind)
    {
        if (lastCatch) Destroy(lastCatch);
        Color[] colors = { new Color(0.30f,0.38f,0.19f), new Color(0.72f,0.48f,0.19f), new Color(0.72f,0.58f,0.31f), new Color(0.55f,0.62f,0.60f) };
        lastCatch = new GameObject("Спіймана риба");
        Vector3 pos = playerCamera.transform.position + playerCamera.transform.forward * 1.45f + Vector3.down * 1.05f;
        lastCatch.transform.position = pos;
        lastCatch.transform.rotation = Quaternion.LookRotation(playerCamera.transform.forward, Vector3.up);
        Material skin = Mat(colors[kind]);
        GameObject body = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        body.name = "Тіло риби"; body.transform.SetParent(lastCatch.transform, false);
        body.transform.localScale = new Vector3(0.20f, 0.16f, kind == 0 ? 0.78f : 0.52f);
        body.GetComponent<Renderer>().material = skin;
        GameObject tail = GameObject.CreatePrimitive(PrimitiveType.Cube);
        tail.name = "Хвіст риби"; tail.transform.SetParent(lastCatch.transform, false);
        tail.transform.localPosition = new Vector3(0,0,-0.43f);
        tail.transform.localScale = new Vector3(0.035f,0.24f,0.22f);
        tail.GetComponent<Renderer>().material = skin;
        fishTail = tail.transform;
        GameObject fin = GameObject.CreatePrimitive(PrimitiveType.Cube);
        fin.name = "Плавець"; fin.transform.SetParent(lastCatch.transform, false);
        fin.transform.localPosition = new Vector3(0,0.11f,-0.02f);
        fin.transform.localScale = new Vector3(0.06f,0.12f,0.28f);
        fin.GetComponent<Renderer>().material = Mat(new Color(0.35f,0.29f,0.16f));
        GameObject eye = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        eye.name = "Око"; eye.transform.SetParent(lastCatch.transform, false);
        eye.transform.localPosition = new Vector3(0.075f,0.025f,0.22f);
        eye.transform.localScale = Vector3.one * 0.035f;
        eye.GetComponent<Renderer>().material = Mat(Color.black);
        fishTailTime = 0;
    }

    void SetStatus(string s) { if(status) status.text=s; }
    Material Mat(Color c) { var m=new Material(Shader.Find("Standard")); m.color=c; return m; }
    GameObject Cube(string n,Vector3 p,Vector3 s,Material m)
    { var o=GameObject.CreatePrimitive(PrimitiveType.Cube); o.name=n; o.transform.position=p; o.transform.localScale=s; o.GetComponent<Renderer>().material=m; return o; }
    void Tree(Vector3 p,Material bark,Material leaves)
    {
        var trunk=GameObject.CreatePrimitive(PrimitiveType.Cylinder); trunk.transform.position=p+Vector3.up*1.3f; trunk.transform.localScale=new Vector3(.35f,1.3f,.35f); trunk.GetComponent<Renderer>().material=bark;
        var crown=GameObject.CreatePrimitive(PrimitiveType.Sphere); crown.transform.position=p+Vector3.up*3.2f; crown.transform.localScale=new Vector3(2.3f,3.1f,2.3f); crown.GetComponent<Renderer>().material=leaves;
    }
    void CreateReed(Vector3 p)
    {
        var r=GameObject.CreatePrimitive(PrimitiveType.Cylinder); r.transform.position=p+Vector3.up*.65f; r.transform.localScale=new Vector3(.035f,.65f,.035f); r.GetComponent<Renderer>().material=Mat(new Color(.31f,.38f,.13f));
    }
    RectTransform Panel(Transform parent,Vector2 a,Vector2 pivot,Vector2 pos,Vector2 size,Color color)
    {
        var o=new GameObject("Панель",typeof(RectTransform),typeof(Image)); o.transform.SetParent(parent,false);
        var r=o.GetComponent<RectTransform>(); r.anchorMin=a;r.anchorMax=a;r.pivot=pivot;r.anchoredPosition=pos;r.sizeDelta=size;o.GetComponent<Image>().color=color;return r;
    }
    Text Label(Transform parent,string value,int size,Vector2 anchor,Vector2 dimensions,Color color)
    {
        var o=new GameObject("Текст",typeof(RectTransform),typeof(Text));o.transform.SetParent(parent,false);
        var r=o.GetComponent<RectTransform>();r.anchorMin=anchor;r.anchorMax=anchor;r.pivot=new Vector2(.5f,.5f);r.anchoredPosition=Vector2.zero;r.sizeDelta=dimensions;
        var t=o.GetComponent<Text>();t.text=value;t.font=Resources.GetBuiltinResource<Font>("Arial.ttf");t.fontSize=size;t.alignment=TextAnchor.MiddleCenter;t.color=color;t.resizeTextForBestFit=true;return t;
    }
    void ButtonUI(Transform parent,string value,Vector2 anchor,Vector2 dimensions,UnityEngine.Events.UnityAction action)
    {
        var r=Panel(parent,anchor,new Vector2(.5f,.5f),Vector2.zero,dimensions,new Color(.06f,.17f,.17f,.92f));
        var b=r.gameObject.AddComponent<Button>();b.onClick.AddListener(action);
        var t=Label(r,value,25,new Vector2(.5f,.5f),dimensions,Color.white);t.transform.SetAsLastSibling();
    }
}