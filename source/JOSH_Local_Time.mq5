//+------------------------------------------------------------------+
//|  JOSH Local Time: a second row of times under the chart, in your  |
//|  own time or another city's, and both clocks in the corner.       |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/local-time"
#property version   "1.00"
#property description "MetaTrader shows the broker's time and cannot change it. This row under the chart shows yours, summer time included."
#property indicator_separate_window
#property indicator_height  34
#property indicator_plots   0
#property indicator_minimum 0
#property indicator_maximum 1

enum ENUM_CITY { MINE,         // This computer's clock
                 UTC,          // UTC
                 LONDON,       // London
                 FRANKFURT,    // Frankfurt, Paris, Madrid
                 NEWYORK,      // New York
                 CHICAGO,      // Chicago
                 LOSANGELES,   // Los Angeles
                 SAOPAULO,     // Sao Paulo
                 ISTANBUL,     // Istanbul
                 DUBAI,        // Dubai
                 INDIA,        // India
                 BANGKOK,      // Bangkok, Jakarta, Hanoi
                 SINGAPORE,    // Singapore, Hong Kong, Kuala Lumpur
                 TOKYO,        // Tokyo, Seoul
                 SYDNEY,       // Sydney
                 OWN };        // My own number of hours from UTC, below
enum ENUM_RULE { US,           // with New York (most forex brokers)
                 EU,           // with Europe
                 NONE };       // never
input ENUM_CITY InpCity  = MINE;            // Show the time of
input double    InpHours = 0;               // My own number of hours from UTC
input ENUM_RULE InpRule  = US;              // The broker's clock changes for summer time
input bool      InpClock = true;            // Both clocks in the corner
input color     InpInk   = C'224,170,64';   // Colour of the times

const string PRE = "JOSH_LT_"; int win = -1;

// Is a moment (in UTC) in summer time? US: second Sunday of March to first of November, 7 and 6 h UTC. EU: last Sundays of March and October, 1 h UTC.
datetime Sunday(const int year, const int mon, const int nth, const int hour)
  {
   MqlDateTime d; ZeroMemory(d); d.year = year; d.mon = mon; d.day = 1; datetime t = StructToTime(d); TimeToStruct(t, d); int first = (7 - d.day_of_week) % 7; // days until the first Sunday
   if(nth > 0) return t + (first + 7 * (nth - 1)) * 86400 + hour * 3600;
   int days = mon == 10 || mon == 3 ? 31 : 30, last = first + 7 * ((days - 1 - first) / 7); return t + last * 86400 + hour * 3600;
  }
bool Summer(const ENUM_RULE rule, const datetime utc)
  {
   if(rule == NONE) return false; MqlDateTime d; TimeToStruct(utc, d);
   return rule == US ? utc >= Sunday(d.year, 3, 2, 7) && utc < Sunday(d.year, 11, 1, 6) : utc >= Sunday(d.year, 3, 0, 1) && utc < Sunday(d.year, 10, 0, 1);
  }
bool SydneySummer(const datetime utc) { MqlDateTime d; TimeToStruct(utc, d); return utc < Sunday(d.year, 4, 1, 0) - 8 * 3600 || utc >= Sunday(d.year, 10, 1, 0) - 8 * 3600; }
int Offset(const datetime utc) // seconds between UTC and the city, at that moment
  {
   switch(InpCity)
     {
      case UTC: return 0;
      case LONDON: return Summer(EU, utc) ? 3600 : 0;
      case FRANKFURT: return Summer(EU, utc) ? 7200 : 3600;
      case NEWYORK: return (Summer(US, utc) ? -4 : -5) * 3600;
      case CHICAGO: return (Summer(US, utc + 0) ? -5 : -6) * 3600;
      case LOSANGELES: return (Summer(US, utc) ? -7 : -8) * 3600;
      case SAOPAULO: return -3 * 3600;
      case ISTANBUL: return 3 * 3600;
      case DUBAI: return 4 * 3600;
      case INDIA: return 19800;
      case BANGKOK: return 7 * 3600;
      case SINGAPORE: return 8 * 3600;
      case TOKYO: return 9 * 3600;
      case SYDNEY: return (SydneySummer(utc) ? 11 : 10) * 3600;
      case OWN: return (int)MathRound(InpHours * 3600);
     }
   return (int)(TimeLocal() - TimeGMT());
  }
string City() { string s[] = {"Your time", "UTC", "London", "Frankfurt", "New York", "Chicago", "Los Angeles", "Sao Paulo", "Istanbul", "Dubai", "India", "Bangkok", "Singapore", "Tokyo", "Sydney", "My time"}; return s[(int)InpCity]; }
// Broker time to UTC. Today's distance is measured; a candle on the other side of a clock change gets one hour more or less.
int Broker() { return (int)MathRound((double)(TimeTradeServer() - TimeGMT()) / 900) * 900; }
datetime ToUtc(const datetime bar)
  {
   int now = Broker(); datetime utc = bar - now; int then = (Summer(InpRule, utc) ? 1 : 0) - (Summer(InpRule, TimeGMT()) ? 1 : 0); return utc - then * 3600;
  }
void Text(const int k, const datetime t, const double y, const string s, const color c, const int size)
  {
   string n = PRE + (string)k; if(ObjectFind(0, n) < 0) { ObjectCreate(0, n, OBJ_TEXT, win, t, y); ObjectSetInteger(0, n, OBJPROP_ANCHOR, ANCHOR_CENTER); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); }
   ObjectMove(0, n, 0, t, y); ObjectSetString(0, n, OBJPROP_TEXT, s); ObjectSetInteger(0, n, OBJPROP_COLOR, c); ObjectSetInteger(0, n, OBJPROP_FONTSIZE, size);
  }
void Draw()
  {
   win = ChartWindowFind(); if(win < 0) return; int bars = (int)ChartGetInteger(0, CHART_FIRST_VISIBLE_BAR), wide = (int)ChartGetInteger(0, CHART_VISIBLE_BARS), px = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS), sec = PeriodSeconds(_Period); if(bars < 0 || wide < 2 || px < 50) return;
   // a round step of your own time that leaves about ninety pixels to each word
   int steps[] = {300, 900, 1800, 3600, 7200, 14400, 21600, 43200, 86400, 172800, 604800, 2592000}, step = 2592000; for(int i = 0; i < ArraySize(steps); i++) if(steps[i] >= sec && (double)steps[i] / sec * px / wide >= 90) { step = steps[i]; break; }
   int k = 0; long before = -1; datetime shownDay = 0;
   for(int b = bars; b >= 0 && k < 60; b--)
     {
      datetime t = iTime(_Symbol, _Period, b); if(t == 0) continue; datetime u = ToUtc(t), mine = u + Offset(u); long cell = (long)mine / step; if(before < 0) { before = cell; continue; } if(cell == before) continue; before = cell;
      MqlDateTime d; TimeToStruct(mine, d); string mon[] = {"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"}; datetime day = mine - mine % 86400; bool newDay = day != shownDay; shownDay = day;
      Text(k++, t, .5, step >= 86400 || newDay ? (string)d.day + " " + mon[d.mon - 1] + (step >= 86400 ? "" : "  " + StringFormat("%02d:%02d", d.hour, d.min)) : StringFormat("%02d:%02d", d.hour, d.min), InpInk, 9);
     }
   for(; k < 60; k++) ObjectDelete(0, PRE + (string)k);
   if(InpClock)
     {
      string n = PRE + "clock"; if(ObjectFind(0, n) < 0) { ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0); ObjectSetInteger(0, n, OBJPROP_CORNER, CORNER_RIGHT_UPPER); ObjectSetInteger(0, n, OBJPROP_ANCHOR, ANCHOR_RIGHT_UPPER); ObjectSetInteger(0, n, OBJPROP_XDISTANCE, 12); ObjectSetInteger(0, n, OBJPROP_YDISTANCE, 46); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); ObjectSetInteger(0, n, OBJPROP_FONTSIZE, 11); }
      datetime g = TimeGMT(); ObjectSetString(0, n, OBJPROP_TEXT, City() + " " + TimeToString(g + Offset(g), TIME_MINUTES | TIME_SECONDS) + "    Broker " + TimeToString(TimeTradeServer(), TIME_MINUTES)); ObjectSetInteger(0, n, OBJPROP_COLOR, InpInk);
     }
   ChartRedraw();
  }
int  OnInit() { IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Local Time"); IndicatorSetInteger(INDICATOR_DIGITS, 0); IndicatorSetInteger(INDICATOR_HEIGHT, 34); EventSetTimer(1); return INIT_SUCCEEDED; }
void OnDeinit(const int reason) { EventKillTimer(); ObjectsDeleteAll(0, PRE); }
void OnTimer() { Draw(); }
void OnChartEvent(const int id, const long &l, const double &d, const string &s) { if(id == CHARTEVENT_CHART_CHANGE) Draw(); }
int  OnCalculate(const int total, const int prev, const int begin, const double &price[]) { return total; }
//+------------------------------------------------------------------+
