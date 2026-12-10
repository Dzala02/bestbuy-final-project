# Turns orders.json (one document per order, with an items array) into
# order_items.csv (one row per order line) for Azure Data Explorer.
# Usage:  .\flatten-orders.ps1
$orders = Get-Content -Raw -LiteralPath "orders.json" | ConvertFrom-Json
$rows = foreach ($o in $orders) {
  foreach ($i in $o.items) {
    [pscustomobject]@{
      orderid    = $o.orderid
      customerid = $o.customerid
      status     = $o.status
      product    = $i.product
      quantity   = $i.quantity
      price      = $i.price
    }
  }
}
$rows | Export-Csv -LiteralPath "order_items.csv" -NoTypeInformation -Encoding ASCII
"Orders: {0}   Order lines: {1}" -f @($orders).Count, @($rows).Count
