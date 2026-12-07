#property strict
#property version "1.00"
#include <Trade/Trade.mqh>

input bool EnableTrading=false;
input long ExpectedLogin=0;
input string ExpectedServer="";
input ulong MagicNumber=708050701;
input uint MaxSpreadPoints=25;
input uint DeviationPoints=10;

const int IntervalSeconds=7*24*60*60;
const int HoldSeconds=5;
CTrade trade;
int lock_handle=INVALID_HANDLE;
datetime next_attempt=0, next_close=0;
string entry_guard;
bool entry_halted=false;

bool CorrectAccount()
{
   return AccountInfoInteger(ACCOUNT_LOGIN)==ExpectedLogin &&
          AccountInfoString(ACCOUNT_SERVER)==ExpectedServer &&
          AccountInfoInteger(ACCOUNT_MARGIN_MODE)==ACCOUNT_MARGIN_MODE_RETAIL_HEDGING;
}

int OnInit()
{
   if(ExpectedLogin<=0 || ExpectedServer=="" || MagicNumber==0 || MaxSpreadPoints==0 || !CorrectAccount())
   {
      Print("KeepAlive: set matching login/server and use a hedging account.");
      return INIT_PARAMETERS_INCORRECT;
   }
   // Exclusive handle across local terminals sharing Common/Files.
   string filename=StringFormat("InactivityKeepAlive_%I64d.lock",ExpectedLogin);
   lock_handle=FileOpen(filename,FILE_READ|FILE_WRITE|FILE_BIN|FILE_COMMON);
   if(lock_handle==INVALID_HANDLE)
   {
      Print("KeepAlive: exclusive account lock unavailable, error ",GetLastError());
      return INIT_FAILED;
   }
   entry_guard=StringFormat("IAKA_%I64d_%I64u",ExpectedLogin,MagicNumber);
   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(DeviationPoints);
   trade.SetAsyncMode(false);
   if(!EventSetMillisecondTimer(250)) return INIT_FAILED;
   Print("KeepAlive: ready; new orders enabled=",EnableTrading,"; symbol=",_Symbol);
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   Comment("");
   if(lock_handle!=INVALID_HANDLE) FileClose(lock_handle);
}

bool CanTrade()
{
   return TerminalInfoInteger(TERMINAL_CONNECTED) && TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) &&
          MQLInfoInteger(MQL_TRADE_ALLOWED) && AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) &&
          AccountInfoInteger(ACCOUNT_TRADE_EXPERT);
}

// Read account-wide market executions, not deposits or balance adjustments.
bool RecentActivity(const datetime now, datetime &latest)
{
   latest=0;
   if(!HistorySelect(now-IntervalSeconds,now)) return false;
   for(int i=HistoryDealsTotal()-1;i>=0;--i)
   {
      ulong deal=HistoryDealGetTicket(i);
      if(deal==0) return false;
      long type=0,timestamp=0;
      if(!HistoryDealGetInteger(deal,DEAL_TYPE,type)) return false;
      if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) continue;
      if(!HistoryDealGetInteger(deal,DEAL_TIME,timestamp) || timestamp<=0) return false;
      if(timestamp>latest) latest=(datetime)timestamp;
   }
   return true;
}

void OnTimer()
{
   if(!CorrectAccount() || !TerminalInfoInteger(TERMINAL_CONNECTED))
   {
      Comment("KeepAlive: account mismatch or disconnected");
      return;
   }
   datetime now=TimeTradeServer();
   if(now<=0) return;
   bool own=false, symbol_busy=false;
   long now_msc=(long)now*1000;
   for(int i=PositionsTotal()-1;i>=0;--i)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0) return;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      symbol_busy=true;
      if((ulong)PositionGetInteger(POSITION_MAGIC)!=MagicNumber) continue;
      own=true;
      long opened=PositionGetInteger(POSITION_TIME_MSC);
      Comment("KeepAlive: managing own position #",ticket);
      if(opened<=0 || now_msc-opened<HoldSeconds*1000 || now<next_close || !CanTrade()) continue;
      next_close=now+2;
      if(!trade.SetTypeFillingBySymbol(_Symbol)) continue;
      bool sent=trade.PositionClose(ticket,DeviationPoints);
      Print("KeepAlive close #",ticket," submitted=",sent,"; ",trade.ResultRetcode()," ",trade.ResultRetcodeDescription(),
            "; still open=",PositionSelectByTicket(ticket));
      return;
   }
   if(own) return;
   if(now<next_attempt) return;
   next_attempt=now+5;
   datetime latest;
   if(!RecentActivity(now,latest)) { Comment("KeepAlive: history unavailable; no entry"); return; }
   if(latest>0 && now-latest<IntervalSeconds)
   {
      Comment("KeepAlive: next due (server time) ",TimeToString(latest+IntervalSeconds,TIME_DATE|TIME_SECONDS));
      return;
   }
   Comment("KeepAlive: due; ",EnableTrading ? "waiting for entry conditions" : "new orders disabled");
   if(!EnableTrading || !CanTrade() || symbol_busy) return;
   if(GlobalVariableCheck(entry_guard))
   {
      Comment("KeepAlive: unresolved order; inspect broker history before deleting ",entry_guard," (F3)");
      return;
   }
   for(int i=OrdersTotal()-1;i>=0;--i)
   {
      if(OrderGetTicket(i)==0 || OrderGetString(ORDER_SYMBOL)==_Symbol) return;
   }
   MqlTick tick;
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   double lots=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   if(!SymbolInfoTick(_Symbol,tick) || point<=0 || lots<=0 || tick.bid<=0 || tick.ask<tick.bid ||
      now-tick.time>10 || tick.time>now+2 || (tick.ask-tick.bid)/point>MaxSpreadPoints) return;
   // Require immediate-or-cancel filling, never leave a resting entry order.
   long filling=SymbolInfoInteger(_Symbol,SYMBOL_FILLING_MODE);
   if((filling & SYMBOL_FILLING_FOK)!=0) trade.SetTypeFilling(ORDER_FILLING_FOK);
   else if((filling & SYMBOL_FILLING_IOC)!=0) trade.SetTypeFilling(ORDER_FILLING_IOC);
   else { Comment("KeepAlive: broker does not advertise FOK/IOC; no entry"); return; }
   if(GlobalVariableSet(entry_guard,(double)now)==0) return;
   GlobalVariablesFlush();
   bool sent=trade.Buy(lots,_Symbol,0,0,0,"InactivityKeepAlive");
   uint ret=trade.ResultRetcode();
   // A definite outcome may retry after history has had time to catch up.
   next_attempt=now+60;
   if(ret==TRADE_RETCODE_DONE || ret==TRADE_RETCODE_DONE_PARTIAL ||
      ret==TRADE_RETCODE_MARKET_CLOSED || ret==TRADE_RETCODE_PRICE_OFF ||
      ret==TRADE_RETCODE_REQUOTE || ret==TRADE_RETCODE_PRICE_CHANGED)
   {
      GlobalVariableDel(entry_guard);
      GlobalVariablesFlush();
   }
   Print("KeepAlive buy volume=",lots,"; submitted=",sent,"; ",ret," ",trade.ResultRetcodeDescription(),
         "; entry locked=",GlobalVariableCheck(entry_guard));
}
