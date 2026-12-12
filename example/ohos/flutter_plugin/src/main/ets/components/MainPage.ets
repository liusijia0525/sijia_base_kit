import { SJMapParser } from './utils/SJUniqueKey'
import { HashMap } from '@kit.ArkTS'

@Component
export struct MainPage {
  @State message: string = 'Hello World'

  build() {
    Row() {
      Column() {
        Text(this.message)
          .fontSize(50)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
    }
    .height('100%')
  }

  onBackPress(): boolean {
    const event : Map<string, Object> =  new Map()
    SJMapParser.getString(event, 'abc')
    return true
  }
}